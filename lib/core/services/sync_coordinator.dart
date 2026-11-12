import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../data/repositories/offline_sync_repositories.dart';
import '../../domain/offline_sync/catalog_remote_client.dart';
import '../../domain/offline_sync/offline_models.dart';
import 'sync_dispatcher.dart';
import 'sync_puller.dart';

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
  });

  final CatalogRemoteClient remote;
  final OfflineSyncRepositories repositories;
  final SyncDispatcher dispatcher;
  final SyncPuller puller;
  Future<void> Function(AuthenticatedProfile profile)? onProfile;
  Future<void> Function()? onSynchronized;
  Future<SyncCycleResult>? _inFlight;
  var _sessionGeneration = 0;

  Future<SyncCycleResult> initialize() => synchronize();

  Future<void> restoreCachedProfile() async {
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
  }

  Future<SyncCycleResult> onConnectivityHint() => synchronize();

  Future<SyncCycleResult> retryNow() => synchronize();

  Future<SyncCycleResult> synchronize() {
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
      final profile = await remote.profile();
      if (!_isCurrentSession(generation)) {
        return const SyncCycleResult(dispatched: null, pulled: null);
      }
      await repositories.profiles.save(profile);
      await repositories.metadata.saveCursor(
        profile.id,
        'profile',
        (profile.updatedAt ?? DateTime.now().toUtc()).toIso8601String(),
      );
      await onProfile?.call(profile);
      if (!_isCurrentSession(generation)) {
        return const SyncCycleResult(dispatched: null, pulled: null);
      }
      final dispatched = await dispatcher.dispatch(profile.id);
      if (!_isCurrentSession(generation)) {
        return const SyncCycleResult(dispatched: null, pulled: null);
      }
      final ownCatalog = await puller.pullOwnCatalog(
        profile.id,
        resourceTypes: _ownedCatalogTypes(profile.profileType),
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

  bool _isCurrentSession(int generation) => generation == _sessionGeneration;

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
