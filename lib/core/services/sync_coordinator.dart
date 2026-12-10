import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../data/repositories/offline_sync_repositories.dart';
import '../../domain/offline_sync/catalog_remote_client.dart';
import '../../domain/offline_sync/offline_models.dart';
import 'sync_dispatcher.dart';
import 'sync_puller.dart';
import 'auth_session.dart';

class SyncCycleResult {
  const SyncCycleResult({
    required this.dispatched,
    required this.pulled,
    this.error,
  });

  final SyncDispatchResult? dispatched;
  final SyncPullResult? pulled;
  final Object? error;

  bool get succeeded => error == null;
}

class SyncCoordinator {
  SyncCoordinator({
    required this.remote,
    required this.repositories,
    required this.dispatcher,
    required this.puller,
    this.onProfile,
    this.onSynchronized,
    this.session,
    this.onSignedOut,
  });

  final CatalogRemoteClient remote;
  final OfflineSyncRepositories repositories;
  final SyncDispatcher dispatcher;
  final SyncPuller puller;
  Future<void> Function(AuthenticatedProfile profile)? onProfile;
  Future<void> Function()? onSynchronized;
  Future<void> Function()? onSignedOut;
  final AuthSession? session;
  bool _privateEnabled = true;
  bool get privateEnabled => _privateEnabled;
  Future<SyncCycleResult>? _inFlight;
  var _sessionGeneration = 0;

  Future<SyncCycleResult> initialize() {
    unawaited(refreshLocalities());
    return synchronize();
  }

  Future<void> refreshLocalities() async {
    final referenceRemote = remote;
    final repository = repositories.localities;
    if (referenceRemote is! LocalityRemoteClient || repository == null) return;
    try {
      await repository.refresh(
        (referenceRemote as LocalityRemoteClient).localities,
      );
    } catch (_) {
      // The validated bundled/cached reference remains available offline.
    }
  }

  Future<void> restoreCachedProfile() async {
    final ended = await repositories.metadata.cursor('_session', 'logout');
    if (ended != null ||
        (session != null && await session!.readToken() == null)) {
      suspendSession();
      if (ended != null) await session?.finishLogout();
      await repositories.profiles.clearActive();
      await onSignedOut?.call();
      return;
    }
    final profile = await repositories.profiles.readActive();
    if (profile != null) {
      await onProfile?.call(profile);
    }
  }

  /// Waits for work that started under the currently active token.
  Future<void> waitForIdle() async {
    await _inFlight;
  }

  /// Selects the profile returned by the latest login or registration before
  /// any follow-up remote refresh is attempted.
  Future<void> activateAuthenticatedProfile(
    AuthenticatedProfile profile,
  ) async {
    _sessionGeneration++;
    await repositories.profiles.save(profile);
    await onProfile?.call(profile);
    await repositories.metadata.saveCursor('_session', 'logout', null);
    session?.allowPrivateAccess();
    _privateEnabled = true;
  }

  void suspendSession() {
    _sessionGeneration++;
    _privateEnabled = false;
    session?.blockPrivateAccess();
  }

  Future<void> markLogoutStarted() =>
      repositories.metadata.saveCursor('_session', 'logout', 'pending');

  Future<void> clearActiveSession() async {
    await repositories.profiles.clearActive();
    await onSignedOut?.call();
  }

  Future<SyncCycleResult> onConnectivityHint() {
    unawaited(refreshLocalities());
    return synchronize();
  }

  Future<SyncCycleResult> retryNow() => synchronize();

  Future<SyncPullResult> refreshPublic({
    bool loadMore = false,
    String? localityId,
    String? category,
    String? query,
  }) async {
    unawaited(refreshLocalities());
    final profile = await repositories.profiles.readActive();
    return puller.pullPublicExperiences(
      profile?.id ?? 'public',
      loadMore: loadMore,
      localityId: localityId,
      category: category,
      query: query,
    );
  }

  Future<SyncCycleResult> synchronize() {
    if (!_privateEnabled) {
      return Future.value(
        const SyncCycleResult(dispatched: null, pulled: null),
      );
    }
    final inFlight = _inFlight;
    if (inFlight != null) {
      return inFlight;
    }
    final generation = _sessionGeneration;
    late final Future<SyncCycleResult> next;
    next = _synchronize(generation).whenComplete(() {
      if (identical(_inFlight, next)) {
        _inFlight = null;
      }
    });
    _inFlight = next;
    return next;
  }

  Future<SyncCycleResult> _synchronize(int generation) async {
    try {
      if (session != null && await session!.readToken() == null) {
        return const SyncCycleResult(dispatched: null, pulled: null);
      }
      if (!_isCurrentSession(generation)) {
        return const SyncCycleResult(dispatched: null, pulled: null);
      }
      final profile = await remote.profile();
      if (!_isCurrentSession(generation)) {
        return const SyncCycleResult(dispatched: null, pulled: null);
      }
      await repositories.profiles.save(
        profile,
        isCurrentSession: () => _isCurrentSession(generation),
      );
      if (!_isCurrentSession(generation)) {
        return const SyncCycleResult(dispatched: null, pulled: null);
      }
      await repositories.metadata.saveCursor(
        profile.id,
        'profile',
        (profile.updatedAt ?? DateTime.now().toUtc()).toIso8601String(),
      );
      await onProfile?.call(profile);
      if (!_isCurrentSession(generation)) {
        return const SyncCycleResult(dispatched: null, pulled: null);
      }
      final dispatched = await dispatcher.dispatch(
        profile.id,
        isCurrentSession: () => _isCurrentSession(generation),
      );
      if (!_isCurrentSession(generation)) {
        return const SyncCycleResult(dispatched: null, pulled: null);
      }
      final ownCatalog = await puller.pullOwnCatalog(
        profile.id,
        resourceTypes: _ownedCatalogTypes(profile.profileType),
        isCurrentSession: () => _isCurrentSession(generation),
      );
      if (!_isCurrentSession(generation)) {
        return const SyncCycleResult(dispatched: null, pulled: null);
      }
      final feed = await puller.pullPublicExperiences(profile.id);
      if (!_isCurrentSession(generation)) {
        return const SyncCycleResult(dispatched: null, pulled: null);
      }
      await onSynchronized?.call();
      return SyncCycleResult(
        dispatched: dispatched,
        pulled: SyncPullResult(
          profileUpdated: true,
          catalogUpdated: ownCatalog.catalogUpdated,
          catalogSkipped: ownCatalog.catalogSkipped,
          publicExperiencesUpdated: feed.publicExperiencesUpdated,
          nextCursor: feed.nextCursor,
        ),
      );
    } on Object catch (error) {
      return SyncCycleResult(dispatched: null, pulled: null, error: error);
    }
  }

  bool _isCurrentSession(int generation) =>
      _privateEnabled && generation == _sessionGeneration;

  Iterable<CatalogResourceType> _ownedCatalogTypes(String profileType) =>
      switch (profileType) {
        'barqueiro' => const [CatalogResourceType.boatTrips],
        'guia' => const [CatalogResourceType.trails],
        'artesa' => const [CatalogResourceType.crafts],
        'cozinheira' => const [CatalogResourceType.meals],
        _ => const [],
      };
}

class SyncLifecycleObserver with WidgetsBindingObserver {
  SyncLifecycleObserver(this._coordinator);

  final SyncCoordinator _coordinator;

  void install() => WidgetsBinding.instance.addObserver(this);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_coordinator.onConnectivityHint());
    }
  }
}
