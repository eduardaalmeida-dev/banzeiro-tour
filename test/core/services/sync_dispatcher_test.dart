import 'dart:io';

import 'package:banzeiro_tour/core/services/remote_catalog_api.dart';
import 'package:banzeiro_tour/core/services/sync_dispatcher.dart';
import 'package:banzeiro_tour/data/local/local_database.dart';
import 'package:banzeiro_tour/data/repositories/offline_sync_repositories.dart';
import 'package:banzeiro_tour/domain/offline_sync/catalog_remote_client.dart';
import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';
import 'package:banzeiro_tour/domain/provider_catalog/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('server-managed craft photo path does not create a redundant update before media upload', () async {
    final directory = await Directory.systemTemp.createTemp(
      'craft-canonical-path-',
    );
    final database = await LocalDatabase.initialize(
      storagePath: directory.path,
    );
    try {
      final repositories = OfflineSyncRepositories.fromDatabase(database);
      await OfflineCatalogRepository(database, ownerUserId: 'owner').saveCraft(
        const Craft(
          id: 'craft',
          photoPath: CraftImagePath.placeholder,
          name: 'Colar',
          rawMaterial: CraftMaterial.naturalSeeds,
          quantity: 3,
          price: 45,
        ),
      );
      final remote = _FakeRemote([
        <String, dynamic>{
          'id': 1,
          'client_uuid': 'craft',
          'version': 1,
          'publication_state': 'published',
          'data': {
            'name': 'Colar',
            'photo_path': null,
            'raw_material': 'Sementes Naturais',
            'quantity': 3,
            'price': '45.00',
          },
        },
      ]);
      final result = await SyncDispatcher(
        database: database,
        outbox: repositories.outbox,
        pendingMedia: repositories.pendingMedia,
        remote: remote,
      ).dispatch('owner');
      expect(result.synchronized, 1);
      expect(database.syncOutbox.values, isEmpty);
      expect(remote.upsertedClientUuids, ['craft']);
      expect(database.crafts.get('craft')['sync_status'], 'synced');
    } finally {
      await database.close();
      await directory.delete(recursive: true);
    }
  });
  test(
    'retries a failed operation in order without duplicating the catalog item',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'banzeiro-sync-dispatcher-test-',
      );
      try {
        final database = await LocalDatabase.initialize(
          storagePath: directory.path,
        );
        final repositories = OfflineSyncRepositories.fromDatabase(database);
        final catalog = OfflineCatalogRepository(
          database,
          ownerUserId: 'provider-1',
        );
        await catalog.saveBoatTrip(_trip('trip-1'));
        final remote = _FakeRemote([
          const RemoteNetworkException(),
          _canonical('trip-1'),
        ]);
        final now = DateTime.utc(2026, 10, 27, 12);

        final first = await SyncDispatcher(
          database: database,
          outbox: repositories.outbox,
          pendingMedia: repositories.pendingMedia,
          remote: remote,
          clock: () => now,
        ).dispatch('provider-1');

        expect(first.failed, 1);
        expect(await repositories.outbox.listReady('provider-1', now), isEmpty);
        expect(
          (database.boatTrips.get('trip-1') as Map)['sync_status'],
          'failed',
        );

        final second = await SyncDispatcher(
          database: database,
          outbox: repositories.outbox,
          pendingMedia: repositories.pendingMedia,
          remote: remote,
          clock: () => now.add(const Duration(seconds: 2)),
        ).dispatch('provider-1');

        expect(second.synchronized, 1);
        expect(remote.upsertedClientUuids, ['trip-1', 'trip-1']);
        expect(
          await repositories.outbox.listReady('provider-1', DateTime.utc(2030)),
          isEmpty,
        );
        final stored = database.boatTrips.get('trip-1') as Map;
        expect(stored['sync_status'], 'synced');
        expect(stored['version'], 1);
        expect(database.boatTrips.length, 1);
        await database.close();
      } finally {
        if (await directory.exists()) {
          await directory.delete(recursive: true);
        }
      }
    },
  );

  test(
    'retains local and remote snapshots when the server reports a conflict',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'banzeiro-sync-conflict-test-',
      );
      try {
        final database = await LocalDatabase.initialize(
          storagePath: directory.path,
        );
        final repositories = OfflineSyncRepositories.fromDatabase(database);
        final catalog = OfflineCatalogRepository(
          database,
          ownerUserId: 'provider-1',
        );
        await catalog.saveBoatTrip(_trip('trip-conflict'));
        final remote = _FakeRemote([
          const RemoteConflictException(
            current: {'client_uuid': 'trip-conflict', 'version': 4},
          ),
        ]);

        final result = await SyncDispatcher(
          database: database,
          outbox: repositories.outbox,
          pendingMedia: repositories.pendingMedia,
          remote: remote,
        ).dispatch('provider-1');

        final stored = database.boatTrips.get('trip-conflict') as Map;
        expect(result.conflicts, 1);
        expect(stored['sync_status'], 'conflict');
        expect(stored['sync_conflict_local'], isA<Map>());
        expect(stored['sync_conflict_remote'], {
          'client_uuid': 'trip-conflict',
          'version': 4,
        });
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
    },
  );
}

BoatTrip _trip(String id) => BoatTrip(
  id: id,
  boatName: 'Voadeira',
  origin: 'Manaus',
  destination: 'Tumbira',
  departureTime: '08:30',
  maxCapacity: 8,
  currentBooked: 0,
  pricePerSeat: 90,
);

Map<String, dynamic> _canonical(String clientUuid) => {
  'id': 10,
  'client_uuid': clientUuid,
  'data': {
    'boat_name': 'Voadeira',
    'origin': 'Manaus',
    'destination': 'Tumbira',
    'departure_time': '08:30',
    'max_capacity': 8,
    'current_booked': 0,
    'price_per_seat': 90,
  },
  'publication_state': 'published',
  'version': 1,
};

class _FakeRemote implements CatalogRemoteClient {
  _FakeRemote(this._upsertResults);

  final List<Object> _upsertResults;
  final List<String> upsertedClientUuids = [];

  @override
  Future<RemoteOwnCatalogPageData> ownCatalog(
    CatalogResourceType resourceType, {
    String? cursor,
  }) async => const RemoteOwnCatalogPageData(items: []);

  @override
  Future<AuthenticatedProfile> profile() => throw UnimplementedError();

  @override
  Future<RemoteCatalogPageData> publicExperiences({
    String? localityId,
    String? category,
    String? query,
    String? cursor,
  }) async => const RemoteCatalogPageData(items: []);

  @override
  Future<Map<String, dynamic>> uploadMedia(PendingMedia media) async =>
      const {};

  @override
  Future<Map<String, dynamic>> upsertCatalog(
    CatalogResourceType resourceType, {
    required String clientUuid,
    required Map<String, dynamic> payload,
    required int version,
  }) async {
    upsertedClientUuids.add(clientUuid);
    final result = _upsertResults.removeAt(0);
    if (result is Map<String, dynamic>) {
      return result;
    }
    throw result;
  }
}
