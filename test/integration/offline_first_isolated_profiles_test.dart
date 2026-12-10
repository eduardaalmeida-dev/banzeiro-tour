import 'dart:io';

import 'package:banzeiro_tour/core/services/sync_dispatcher.dart';
import 'package:banzeiro_tour/core/services/sync_puller.dart';
import 'package:banzeiro_tour/data/local/local_database.dart';
import 'package:banzeiro_tour/data/repositories/offline_sync_repositories.dart';
import 'package:banzeiro_tour/domain/offline_sync/catalog_remote_client.dart';
import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';
import 'package:banzeiro_tour/domain/provider_catalog/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('two isolated profiles preserve offline private work and publish only the verified public projection after reconnection', () async {
    final providerDirectory = await Directory.systemTemp.createTemp(
      'banzeiro-offline-provider-flow-',
    );
    final touristDirectory = await Directory.systemTemp.createTemp(
      'banzeiro-offline-tourist-flow-',
    );
    LocalDatabase? providerDatabase;
    LocalDatabase? touristDatabase;

    try {
      providerDatabase = await LocalDatabase.initialize(
        storagePath: providerDirectory.path,
      );
      final providerRepositories = OfflineSyncRepositories.fromDatabase(
        providerDatabase,
      );
      await providerRepositories.profiles.save(_verifiedProvider);
      final providerCatalog = OfflineCatalogRepository(
        providerDatabase,
        ownerUserId: _verifiedProvider.id,
      );

      await providerCatalog.saveBoatTrip(
        const BoatTrip(
          id: 'offline-trip',
          boatName: 'Voadeira da Ana',
          origin: 'Manaus',
          destination: 'Tumbira',
          departureTime: '08:30',
          maxCapacity: 8,
          currentBooked: 0,
          pricePerSeat: 90,
        ),
      );
      expect(
        await providerRepositories.outbox.listReady(
          _verifiedProvider.id,
          DateTime.utc(2030),
        ),
        hasLength(1),
      );
      await providerDatabase.close();
      providerDatabase = null;

      providerDatabase = await LocalDatabase.initialize(
        storagePath: providerDirectory.path,
      );
      final reopenedProviderRepositories = OfflineSyncRepositories.fromDatabase(
        providerDatabase,
      );
      expect(
        await reopenedProviderRepositories.outbox.listReady(
          _verifiedProvider.id,
          DateTime.utc(2030),
        ),
        hasLength(1),
      );

      final remote = _VerifiedPublicRemote();
      final dispatch = await SyncDispatcher(
        database: providerDatabase,
        outbox: reopenedProviderRepositories.outbox,
        pendingMedia: reopenedProviderRepositories.pendingMedia,
        remote: remote,
      ).dispatch(_verifiedProvider.id);
      expect(dispatch.synchronized, 1);
      expect(
        (providerDatabase.boatTrips.get('offline-trip') as Map)['sync_status'],
        'synced',
      );
      await providerDatabase.close();
      providerDatabase = null;

      touristDatabase = await LocalDatabase.initialize(
        storagePath: touristDirectory.path,
      );
      final touristRepositories = OfflineSyncRepositories.fromDatabase(
        touristDatabase,
      );
      await touristRepositories.profiles.save(_tourist);
      await touristDatabase.legacyCatalogRecords.put('legacy-item', {
        'id': 'legacy-item',
        'boat_name': 'Registro sem proprietario',
        'legacy_unowned': true,
      });

      await SyncPuller(
        database: touristDatabase,
        repositories: touristRepositories,
        remote: remote,
      ).pullPublicExperiences(_tourist.id);

      final publicExperiences = await touristRepositories.publicExperiences
          .list();
      expect(publicExperiences, hasLength(1));
      expect(publicExperiences.single.id, 'verified-public-trip');
      expect(publicExperiences.single.providerName, _verifiedProvider.name);
      expect(touristDatabase.boatTrips.isEmpty, isTrue);
      expect(
        publicExperiences.single.toMap().keys,
        isNot(containsAll(['phone', 'email', 'owner_user_id'])),
      );
      expect(touristDatabase.legacyCatalogRecords.length, 1);
    } finally {
      await providerDatabase?.close();
      await touristDatabase?.close();
      if (await providerDirectory.exists()) {
        await providerDirectory.delete(recursive: true);
      }
      if (await touristDirectory.exists()) {
        await touristDirectory.delete(recursive: true);
      }
    }
  });
}

const _verifiedProvider = AuthenticatedProfile(
  id: 'provider-verified',
  name: 'Ana Barqueira',
  email: 'ana@example.test',
  profileType: 'barqueiro',
  verified: true,
);

const _tourist = AuthenticatedProfile(
  id: 'tourist-profile',
  name: 'Visitante',
  email: 'visitante@example.test',
  profileType: 'turista',
);

class _VerifiedPublicRemote implements CatalogRemoteClient {
  @override
  Future<RemoteOwnCatalogPageData> ownCatalog(
    CatalogResourceType resourceType, {
    String? cursor,
  }) async => const RemoteOwnCatalogPageData(items: []);

  @override
  Future<AuthenticatedProfile> profile() async => _verifiedProvider;

  @override
  Future<RemoteCatalogPageData> publicExperiences({
    String? localityId,
    String? category,
    String? query,
    String? cursor,
  }) async => const RemoteCatalogPageData(
    items: [
      PublicExperience(
        id: 'verified-public-trip',
        category: 'boats',
        title: 'Manaus para Tumbira',
        providerName: 'Ana Barqueira',
        subtitle: '08:30',
        price: 90,
        priceUnit: 'por vaga',
      ),
    ],
  );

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
    'data': payload,
    'publication_state': 'published',
    'version': version + 1,
  };
}
