import 'dart:io';

import 'package:banzeiro_tour/core/services/sync_puller.dart';
import 'package:banzeiro_tour/data/local/local_database.dart';
import 'package:banzeiro_tour/data/repositories/offline_sync_repositories.dart';
import 'package:banzeiro_tour/domain/offline_sync/catalog_remote_client.dart';
import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('pulls independent profile, catalog and public feed without overwriting pending edits', () async {
    final directory = await Directory.systemTemp.createTemp(
      'banzeiro-sync-puller-test-',
    );
    try {
      final database = await LocalDatabase.initialize(
        storagePath: directory.path,
      );
      final repositories = OfflineSyncRepositories.fromDatabase(database);
      await database.boatTrips.put('clean-trip', {
        'id': 'clean-trip',
        'owner_user_id': 'provider-1',
        'boat_name': 'Nome antigo',
        'sync_status': 'synced',
      });
      await database.boatTrips.put('pending-trip', {
        'id': 'pending-trip',
        'owner_user_id': 'provider-1',
        'boat_name': 'Minha alteração local',
        'sync_status': 'pending',
      });
      final remote = _PullRemote();
      final puller = SyncPuller(
        database: database,
        repositories: repositories,
        remote: remote,
      );

      final profileResult = await puller.pullProfile();
      final catalogResult = await puller.pullOwnCatalog('provider-1');
      final feedResult = await puller.pullPublicExperiences('provider-1');

      expect(profileResult.profileUpdated, isTrue);
      expect((await repositories.profiles.read('provider-1'))?.name, 'Ana');
      expect(catalogResult.catalogUpdated, 1);
      expect(catalogResult.catalogSkipped, 1);
      expect(
        await repositories.metadata.cursor('provider-1', 'catalog:boat_trips'),
        '20',
      );
      expect(
        (database.boatTrips.get('clean-trip') as Map)['boat_name'],
        'Nome remoto',
      );
      expect(
        (database.boatTrips.get('pending-trip') as Map)['boat_name'],
        'Minha alteração local',
      );
      expect(feedResult.nextCursor, '20');
      expect(
        await repositories.metadata.cursor('provider-1', 'public::'),
        '20',
      );
      final publicRaw =
          database.publicExperiences.get('boats:clean-trip') as Map;
      expect(publicRaw['email'], isNull);
      expect(publicRaw['provider_name'], 'Ana');
      await database.close();
    } finally {
      if (await directory.exists()) {
        await directory.delete(recursive: true);
      }
    }
  });
}

class _PullRemote implements CatalogRemoteClient {
  @override
  Future<RemoteOwnCatalogPageData> ownCatalog(
    CatalogResourceType resourceType, {
    String? cursor,
  }) async {
    if (resourceType != CatalogResourceType.boatTrips) {
      return const RemoteOwnCatalogPageData(items: []);
    }
    return RemoteOwnCatalogPageData(
      nextCursor: '20',
      items: [
        {
          'id': 1,
          'client_uuid': 'clean-trip',
          'version': 2,
          'publication_state': 'published',
          'data': {'boat_name': 'Nome remoto'},
        },
        {
          'id': 2,
          'client_uuid': 'pending-trip',
          'version': 2,
          'publication_state': 'published',
          'data': {'boat_name': 'Não deve substituir'},
        },
      ],
    );
  }

  @override
  Future<AuthenticatedProfile> profile() async => const AuthenticatedProfile(
    id: 'provider-1',
    name: 'Ana',
    email: 'ana@example.test',
    profileType: 'barqueiro',
    verified: true,
  );

  @override
  Future<RemoteCatalogPageData> publicExperiences({
    String? localityId,
    String? category,
    String? query,
    String? cursor,
  }) async => const RemoteCatalogPageData(
    nextCursor: '20',
    items: [
      PublicExperience(
        id: 'boats:clean-trip',
        category: 'boats',
        title: 'Manaus → Tumbira',
        providerName: 'Ana',
        price: 90,
      ),
    ],
  );

  @override
  Future<Map<String, dynamic>> uploadMedia(PendingMedia media) =>
      throw UnimplementedError();

  @override
  Future<Map<String, dynamic>> upsertCatalog(
    CatalogResourceType resourceType, {
    required String clientUuid,
    required Map<String, dynamic> payload,
    required int version,
  }) => throw UnimplementedError();
}
