import 'dart:io';
import 'dart:typed_data';

import 'package:banzeiro_tour/data/local/local_database.dart';
import 'package:banzeiro_tour/data/repositories/provider_catalog_repositories.dart';
import 'package:banzeiro_tour/domain/provider_catalog/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

void main() {
  test(
    'creates versioned empty boxes and preserves compatible records',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'banzeiro-catalog-test-',
      );
      try {
        final first = await LocalDatabase.initialize(
          storagePath: directory.path,
        );
        expect(
          first.schemaMeta.get('schema_version'),
          LocalDatabase.schemaVersion,
        );
        expect(first.boatTrips.values, isEmpty);
        await first.boatTrips.put('trip-1', {
          'id': 'trip-1',
          'boat_name': 'Voadeira',
          'origin': 'Manaus',
          'destination': 'Tumbira',
          'departure_time': '08:30',
          'max_capacity': 8,
          'current_booked': 0,
          'price_per_seat': 90,
        });
        await first.close();

        final reopened = await LocalDatabase.initialize(
          storagePath: directory.path,
        );
        expect(
          reopened.schemaMeta.get('schema_version'),
          LocalDatabase.schemaVersion,
        );
        expect(reopened.boatTrips.get('trip-1'), isNotNull);
        await reopened.close();
      } finally {
        if (await directory.exists()) {
          await directory.delete(recursive: true);
        }
      }
    },
  );

  test(
    'quarantines ownerless v1 catalog records during the v2 migration',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'banzeiro-catalog-v1-migration-test-',
      );
      try {
        Hive.init(directory.path);
        final schema = await Hive.openBox<dynamic>('schema_meta');
        final trips = await Hive.openBox<dynamic>(LocalDatabase.boatTripsBox);
        await schema.put('schema_version', 1);
        await trips.put('legacy-trip', {
          'id': 'legacy-trip',
          'boat_name': 'Sem proprietário',
        });
        await trips.put('owned-trip', {
          'id': 'owned-trip',
          'boat_name': 'Com proprietário',
          'owner_user_id': 'provider-1',
        });
        await Hive.close();

        final migrated = await LocalDatabase.initialize(
          storagePath: directory.path,
        );

        expect(migrated.boatTrips.get('legacy-trip'), isNull);
        expect(migrated.boatTrips.get('owned-trip'), isNotNull);
        expect(migrated.legacyCatalogRecords.get('boat_trips:legacy-trip'), {
          'id': 'legacy-trip',
          'boat_name': 'Sem proprietário',
          'legacy_source_box': 'boat_trips',
          'legacy_key': 'legacy-trip',
          'legacy_unowned': true,
        });
        expect(migrated.profiles, isNotNull);
        expect(migrated.publicExperiences, isNotNull);
        expect(migrated.syncOutbox, isNotNull);
        expect(migrated.syncMeta, isNotNull);
        expect(migrated.pendingMedia, isNotNull);
        await migrated.close();
      } finally {
        if (await directory.exists()) {
          await directory.delete(recursive: true);
        }
      }
    },
  );

  test('keeps all catalogs isolated and persists bounded updates', () async {
    final directory = await Directory.systemTemp.createTemp(
      'banzeiro-catalog-repositories-test-',
    );
    try {
      final database = await LocalDatabase.initialize(
        storagePath: directory.path,
      );
      final repositories = ProviderCatalogRepositories.fromDatabase(database);
      const craftId = 'craft-1';

      await repositories.boatTrips.save(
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
      await repositories.trails.save(
        const Trail(
          id: 'trail-1',
          name: 'Trilha da Samaúma',
          level: TrailLevel.moderate,
          duration: '2h',
          gpsCoordinates: 'Não capturado',
          maxPeople: 10,
        ),
      );
      await repositories.crafts.save(
        const Craft(
          id: craftId,
          photoPath: CraftImagePath.placeholder,
          name: 'Colar',
          rawMaterial: CraftMaterial.naturalSeeds,
          quantity: 2,
          price: 45,
        ),
      );
      await repositories.meals.save(
        const Meal(
          id: 'meal-1',
          mealType: MealType.forestLunch,
          dishName: 'Peixe Moqueado',
          timeWindow: '11:30 - 13:30',
          maxPortions: 4,
          reservedPortions: 0,
          price: 45,
        ),
      );

      final imagePath = await repositories.craftImages.save(
        craftId,
        Uint8List.fromList([1, 2, 3]),
      );
      final craft = await repositories.crafts.updateQuantity(craftId, -5);
      final meal = await repositories.meals.updateReservedPortions(
        'meal-1',
        99,
      );

      expect(await repositories.boatTrips.list(), hasLength(1));
      expect(await repositories.trails.list(), hasLength(1));
      expect(await repositories.crafts.list(), hasLength(1));
      expect(await repositories.meals.list(), hasLength(1));
      expect(craft?.quantity, 0);
      expect(meal?.reservedPortions, 4);
      expect(
        await repositories.craftImages.read(imagePath),
        orderedEquals([1, 2, 3]),
      );
      expect(
        await repositories.craftImages.read(CraftImagePath.placeholder),
        isNull,
      );
      await database.close();
    } finally {
      if (await directory.exists()) {
        await directory.delete(recursive: true);
      }
    }
  });

  test(
    'scoped catalog repositories never expose another owner records',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'banzeiro-catalog-owner-isolation-test-',
      );
      try {
        final database = await LocalDatabase.initialize(
          storagePath: directory.path,
        );
        final firstOwner = ProviderCatalogRepositories.fromDatabase(
          database,
          ownerUserId: 'provider-1',
        );
        final secondOwner = ProviderCatalogRepositories.fromDatabase(
          database,
          ownerUserId: 'provider-2',
        );

        await firstOwner.boatTrips.save(
          const BoatTrip(
            id: 'trip-provider-1',
            boatName: 'Voadeira da Ana',
            origin: 'Manaus',
            destination: 'Tumbira',
            departureTime: '08:30',
            maxCapacity: 8,
            currentBooked: 0,
            pricePerSeat: 90,
          ),
        );
        await secondOwner.boatTrips.save(
          const BoatTrip(
            id: 'trip-provider-2',
            boatName: 'Voadeira do Beto',
            origin: 'Manaus',
            destination: 'Tumbira',
            departureTime: '09:30',
            maxCapacity: 8,
            currentBooked: 0,
            pricePerSeat: 90,
          ),
        );

        final firstTrips = await firstOwner.boatTrips.list();
        final secondTrips = await secondOwner.boatTrips.list();

        expect(firstTrips.single.id, 'trip-provider-1');
        expect(firstTrips.single.syncMetadata.ownerUserId, 'provider-1');
        expect(secondTrips.single.id, 'trip-provider-2');
        expect(secondTrips.single.syncMetadata.ownerUserId, 'provider-2');
        await database.close();
      } finally {
        if (await directory.exists()) {
          await directory.delete(recursive: true);
        }
      }
    },
  );
}
