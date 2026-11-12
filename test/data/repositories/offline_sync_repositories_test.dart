import 'dart:io';

import 'package:banzeiro_tour/data/local/local_database.dart';
import 'package:banzeiro_tour/data/repositories/offline_sync_repositories.dart';
import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';
import 'package:banzeiro_tour/domain/provider_catalog/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'persists profile, public projection, local catalog and outbox together',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'banzeiro-offline-repositories-test-',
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

        await repositories.profiles.save(
          const AuthenticatedProfile(
            id: 'provider-1',
            name: 'Ana Barqueira',
            email: 'ana@example.test',
            profileType: 'barqueiro',
            serviceDescription: 'Travessias seguras',
            verified: true,
          ),
        );
        await repositories.publicExperiences.savePage([
          const PublicExperience(
            id: 'experience-1',
            category: 'boats',
            title: 'Manaus → Tumbira',
            providerName: 'Ana Barqueira',
            price: 90,
          ),
        ]);
        final trip = await catalog.saveBoatTrip(
          const BoatTrip(
            id: 'client-trip-1',
            boatName: 'Voadeira da Ana',
            origin: 'Manaus',
            destination: 'Tumbira',
            departureTime: '08:30',
            maxCapacity: 8,
            currentBooked: 0,
            pricePerSeat: 90,
          ),
        );

        expect(trip.syncMetadata.ownerUserId, 'provider-1');
        expect(trip.syncMetadata.status, CatalogSyncStatus.pending);
        final queued = await repositories.outbox.listReady(
          'provider-1',
          DateTime.now(),
        );
        expect(queued, hasLength(1));
        expect(queued.single.resourceId, 'client-trip-1');
        expect(
          (await repositories.profiles.read('provider-1'))?.name,
          'Ana Barqueira',
        );
        expect((await repositories.profiles.readActive())?.id, 'provider-1');
        expect(
          (await repositories.publicExperiences.list(query: 'tumbira'))
              .single
              .id,
          'experience-1',
        );
        await database.close();

        final reopened = await LocalDatabase.initialize(
          storagePath: directory.path,
        );
        final reopenedRepositories = OfflineSyncRepositories.fromDatabase(
          reopened,
        );
        expect(
          (await reopenedRepositories.profiles.read('provider-1'))?.verified,
          isTrue,
        );
        expect(
          (await reopenedRepositories.profiles.readActive())?.id,
          'provider-1',
        );
        expect(
          await reopenedRepositories.outbox.listReady(
            'provider-1',
            DateTime.now(),
          ),
          hasLength(1),
        );
        await reopened.close();
      } finally {
        if (await directory.exists()) {
          await directory.delete(recursive: true);
        }
      }
    },
  );

  test(
    'keeps pending media offline and rejects legacy catalog records',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'banzeiro-pending-media-test-',
      );
      try {
        final database = await LocalDatabase.initialize(
          storagePath: directory.path,
        );
        final repositories = OfflineSyncRepositories.fromDatabase(database);
        await repositories.pendingMedia.save(
          PendingMedia(
            id: 'media-1',
            ownerUserId: 'provider-1',
            resourceType: CatalogResourceType.crafts,
            resourceId: 'craft-1',
            bytes: const [1, 2, 3],
            createdAt: DateTime.utc(2026, 10, 27),
          ),
        );

        final media = await repositories.pendingMedia.forResource(
          ownerUserId: 'provider-1',
          resourceType: CatalogResourceType.crafts,
          resourceId: 'craft-1',
        );
        expect(media.single.bytes, orderedEquals([1, 2, 3]));
        await repositories.pendingMedia.markUploaded('media-1');
        expect(
          (await repositories.pendingMedia.forResource(
            ownerUserId: 'provider-1',
            resourceType: CatalogResourceType.crafts,
            resourceId: 'craft-1',
          )).single.uploaded,
          isTrue,
        );

        final catalog = OfflineCatalogRepository(
          database,
          ownerUserId: 'provider-1',
        );
        final legacyCraft = Craft(
          id: 'legacy-craft',
          photoPath: CraftImagePath.placeholder,
          name: 'Colar legado',
          rawMaterial: CraftMaterial.naturalSeeds,
          quantity: 1,
          price: 10,
          syncMetadata: const CatalogSyncMetadata(
            legacyUnowned: true,
            status: CatalogSyncStatus.legacy,
          ),
        );

        await expectLater(catalog.saveCraft(legacyCraft), throwsStateError);
        expect(
          await repositories.outbox.listReady('provider-1', DateTime.now()),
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
