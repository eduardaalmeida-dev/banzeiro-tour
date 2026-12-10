import 'dart:io';

import 'package:banzeiro_tour/core/services/remote_catalog_api.dart';
import 'package:banzeiro_tour/core/services/sync_coordinator.dart';
import 'package:banzeiro_tour/core/services/sync_dispatcher.dart';
import 'package:banzeiro_tour/core/services/sync_puller.dart';
import 'package:banzeiro_tour/data/local/local_database.dart';
import 'package:banzeiro_tour/data/repositories/offline_sync_repositories.dart';
import 'package:banzeiro_tour/domain/offline_sync/catalog_remote_client.dart';
import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';
import 'package:banzeiro_tour/domain/provider_catalog/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a failed reachability hint preserves the queue and manual retry releases it', () async {
    final directory = await Directory.systemTemp.createTemp(
      'banzeiro-sync-coordinator-test-',
    );
    try {
      final database = await LocalDatabase.initialize(
        storagePath: directory.path,
      );
      final repositories = OfflineSyncRepositories.fromDatabase(database);
      await OfflineCatalogRepository(
        database,
        ownerUserId: 'provider-1',
      ).saveBoatTrip(
        const BoatTrip(
          id: 'trip-1',
          boatName: 'Voadeira',
          origin: 'Manaus',
          destination: 'Tumbira',
          departureTime: '08:30',
          maxCapacity: 8,
          currentBooked: 0,
          pricePerSeat: 90,
        ),
      );
      final remote = _CoordinatorRemote();
      var synchronizedCallbacks = 0;
      final coordinator = SyncCoordinator(
        remote: remote,
        repositories: repositories,
        dispatcher: SyncDispatcher(
          database: database,
          outbox: repositories.outbox,
          pendingMedia: repositories.pendingMedia,
          remote: remote,
        ),
        puller: SyncPuller(
          database: database,
          repositories: repositories,
          remote: remote,
        ),
        onSynchronized: () async => synchronizedCallbacks++,
      );

      final unreachable = await coordinator.onConnectivityHint();
      expect(unreachable.succeeded, isFalse);
      expect(
        await repositories.outbox.listReady('provider-1', DateTime.utc(2030)),
        hasLength(1),
      );

      remote.reachable = true;
      final retried = await coordinator.retryNow();
      expect(retried.succeeded, isTrue);
      expect(retried.dispatched?.synchronized, 1);
      expect(synchronizedCallbacks, 1);
      expect(
        await repositories.outbox.listReady('provider-1', DateTime.utc(2030)),
        isEmpty,
      );
      await database.close();
    } finally {
      if (await directory.exists()) {
        await directory.delete(recursive: true);
      }
    }
  });

  test(
    'activating a new authenticated profile replaces the active local account',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'banzeiro-sync-account-switch-test-',
      );
      try {
        final database = await LocalDatabase.initialize(
          storagePath: directory.path,
        );
        final repositories = OfflineSyncRepositories.fromDatabase(database);
        const tourist = AuthenticatedProfile(
          id: 'tourist-1',
          name: 'Turista anterior',
          email: 'turista@example.test',
          profileType: 'turista',
        );
        const guide = AuthenticatedProfile(
          id: 'guide-2',
          name: 'Guia atual',
          email: 'guia@example.test',
          profileType: 'guia',
          serviceDescription: 'Trilhas guiadas',
        );
        await repositories.profiles.save(tourist);
        final activatedProfiles = <String>[];
        final remote = _CoordinatorRemote();
        final coordinator = SyncCoordinator(
          remote: remote,
          repositories: repositories,
          dispatcher: SyncDispatcher(
            database: database,
            outbox: repositories.outbox,
            pendingMedia: repositories.pendingMedia,
            remote: remote,
          ),
          puller: SyncPuller(
            database: database,
            repositories: repositories,
            remote: remote,
          ),
          onProfile: (profile) async => activatedProfiles.add(profile.id),
        );

        await coordinator.activateAuthenticatedProfile(guide);

        expect((await repositories.profiles.readActive())?.id, guide.id);
        expect((await repositories.profiles.read(tourist.id))?.id, tourist.id);
        expect(activatedProfiles, [guide.id]);
        await database.close();
      } finally {
        if (await directory.exists()) {
          await directory.delete(recursive: true);
        }
      }
    },
  );

  test('a tourist refreshes public experiences without requesting a private catalog', () async {
    final directory = await Directory.systemTemp.createTemp(
      'banzeiro-tourist-public-sync-test-',
    );
    try {
      final database = await LocalDatabase.initialize(
        storagePath: directory.path,
      );
      final repositories = OfflineSyncRepositories.fromDatabase(database);
      final remote = _CoordinatorRemote(
        reachable: true,
        authenticatedProfile: const AuthenticatedProfile(
          id: 'tourist-1',
          name: 'Leo',
          email: 'leo@example.test',
          profileType: 'turista',
        ),
        publicItems: const [
          PublicExperience(
            id: 'trails:guide-trail',
            category: 'trails',
            title: 'Trilha do guia',
            providerName: 'Guia',
          ),
        ],
      );
      final coordinator = SyncCoordinator(
        remote: remote,
        repositories: repositories,
        dispatcher: SyncDispatcher(
          database: database,
          outbox: repositories.outbox,
          pendingMedia: repositories.pendingMedia,
          remote: remote,
        ),
        puller: SyncPuller(
          database: database,
          repositories: repositories,
          remote: remote,
        ),
      );

      final result = await coordinator.retryNow();

      expect(result.succeeded, isTrue);
      expect(remote.ownCatalogCalls, isEmpty);
      expect(remote.publicExperienceRequests, 1);
      expect(
        (await repositories.publicExperiences.list()).single.id,
        'trails:guide-trail',
      );
      await database.close();
    } finally {
      if (await directory.exists()) {
        await directory.delete(recursive: true);
      }
    }
  });

  test('each provider refreshes only its authorized private catalog', () async {
    final directory = await Directory.systemTemp.createTemp(
      'banzeiro-provider-catalog-scope-test-',
    );
    try {
      final database = await LocalDatabase.initialize(
        storagePath: directory.path,
      );
      final repositories = OfflineSyncRepositories.fromDatabase(database);
      const resourcesByProfile = {
        'barqueiro': CatalogResourceType.boatTrips,
        'guia': CatalogResourceType.trails,
        'artesa': CatalogResourceType.crafts,
        'cozinheira': CatalogResourceType.meals,
      };

      for (final entry in resourcesByProfile.entries) {
        final remote = _CoordinatorRemote(
          reachable: true,
          authenticatedProfile: AuthenticatedProfile(
            id: '${entry.key}-1',
            name: entry.key,
            email: '${entry.key}@example.test',
            profileType: entry.key,
            verified: true,
          ),
        );
        final coordinator = SyncCoordinator(
          remote: remote,
          repositories: repositories,
          dispatcher: SyncDispatcher(
            database: database,
            outbox: repositories.outbox,
            pendingMedia: repositories.pendingMedia,
            remote: remote,
          ),
          puller: SyncPuller(
            database: database,
            repositories: repositories,
            remote: remote,
          ),
        );

        final result = await coordinator.retryNow();

        expect(result.succeeded, isTrue);
        expect(remote.ownCatalogCalls, [entry.value]);
        expect(remote.publicExperienceRequests, 1);
      }
      await database.close();
    } finally {
      if (await directory.exists()) {
        await directory.delete(recursive: true);
      }
    }
  });
}

class _CoordinatorRemote implements CatalogRemoteClient {
  _CoordinatorRemote({
    this.reachable = false,
    this.authenticatedProfile = const AuthenticatedProfile(
      id: 'provider-1',
      name: 'Ana',
      email: 'ana@example.test',
      profileType: 'barqueiro',
      verified: true,
    ),
    this.publicItems = const [],
  });

  bool reachable;
  final AuthenticatedProfile authenticatedProfile;
  final List<PublicExperience> publicItems;
  final List<CatalogResourceType> ownCatalogCalls = [];
  var publicExperienceRequests = 0;

  @override
  Future<RemoteOwnCatalogPageData> ownCatalog(
    CatalogResourceType resourceType, {
    String? cursor,
  }) async {
    ownCatalogCalls.add(resourceType);
    return const RemoteOwnCatalogPageData(items: []);
  }

  @override
  Future<AuthenticatedProfile> profile() async {
    if (!reachable) {
      throw const RemoteNetworkException();
    }
    return authenticatedProfile;
  }

  @override
  Future<RemoteCatalogPageData> publicExperiences({
    String? localityId,
    String? category,
    String? query,
    String? cursor,
  }) async {
    publicExperienceRequests++;
    return RemoteCatalogPageData(items: publicItems);
  }

  @override
  Future<Map<String, dynamic>> uploadMedia(PendingMedia media) async =>
      const {};

  @override
  Future<Map<String, dynamic>> upsertCatalog(
    CatalogResourceType resourceType, {
    required String clientUuid,
    required Map<String, dynamic> payload,
    required int version,
  }) async => {
    'id': 1,
    'client_uuid': clientUuid,
    'data': {'boat_name': 'Voadeira'},
    'publication_state': 'published',
    'version': 1,
  };
}
