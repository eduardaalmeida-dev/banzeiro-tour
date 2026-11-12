import 'dart:io';

import 'package:banzeiro_tour/data/local/local_database.dart';
import 'package:banzeiro_tour/data/repositories/offline_sync_repositories.dart';
import 'package:banzeiro_tour/data/repositories/provider_catalog_repositories.dart';
import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';
import 'package:banzeiro_tour/domain/provider_catalog/models.dart';
import 'package:banzeiro_tour/presentation/provider/state/provider_catalog_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'a provider form confirmation updates local UI and durable outbox first',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'banzeiro-provider-controller-offline-test-',
      );
      try {
        final database = await LocalDatabase.initialize(
          storagePath: directory.path,
        );
        final controller = ProviderCatalogController.withRepositories(
          ProviderCatalogRepositories.fromDatabase(
            database,
            ownerUserId: 'provider-1',
          ),
          profile: const AuthenticatedProfile(
            id: 'provider-1',
            name: 'Ana',
            email: 'ana@example.test',
            profileType: 'barqueiro',
          ),
        );
        await controller.initialize();

        await controller.createBoatTrip(
          const BoatTrip(
            id: '11111111-1111-4111-8111-111111111111',
            boatName: 'Voadeira',
            origin: 'Manaus',
            destination: 'Tumbira',
            departureTime: '08:30',
            maxCapacity: 8,
            currentBooked: 0,
            pricePerSeat: 90,
          ),
        );

        expect(controller.boatTrips.items, hasLength(1));
        expect(
          controller.boatTrips.items.single.syncMetadata.status,
          CatalogSyncStatus.pending,
        );
        expect(
          await OfflineSyncRepositories.fromDatabase(database).outbox
              .listReady('provider-1', DateTime.utc(2030)),
          hasLength(1),
        );
        await database.close();

        final reopened = await LocalDatabase.initialize(
          storagePath: directory.path,
        );
        final persisted = await ProviderCatalogRepositories.fromDatabase(
          reopened,
          ownerUserId: 'provider-1',
        ).boatTrips.list();
        expect(persisted.single.id, '11111111-1111-4111-8111-111111111111');
        await reopened.close();
      } finally {
        if (await directory.exists()) {
          await directory.delete(recursive: true);
        }
      }
    },
  );
}
