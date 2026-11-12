import 'package:banzeiro_tour/domain/provider_catalog/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const metadata = CatalogSyncMetadata(
    ownerUserId: 'provider-1',
    serverId: 'remote-99',
    version: 3,
    publicationState: 'published',
    status: CatalogSyncStatus.synced,
  );

  test('catalog models persist ownership and synchronization metadata', () {
    const boat = BoatTrip(
      id: 'boat-uuid',
      boatName: 'Voadeira',
      origin: 'Manaus',
      destination: 'Tumbira',
      departureTime: '08:30',
      maxCapacity: 8,
      currentBooked: 99,
      pricePerSeat: 90,
      syncMetadata: metadata,
    );
    const trail = Trail(
      id: 'trail-uuid',
      name: 'Samaúma',
      level: TrailLevel.moderate,
      duration: '2h',
      gpsCoordinates: '01.2,-60.2',
      maxPeople: 10,
      syncMetadata: metadata,
    );
    const craft = Craft(
      id: 'craft-uuid',
      photoPath: 'asset://craft-placeholder',
      name: 'Colar',
      rawMaterial: CraftMaterial.naturalSeeds,
      quantity: 2,
      price: 45,
      syncMetadata: metadata,
    );
    const meal = Meal(
      id: 'meal-uuid',
      mealType: MealType.forestLunch,
      dishName: 'Peixe',
      timeWindow: '11:30 - 13:30',
      maxPortions: 4,
      reservedPortions: 99,
      price: 45,
      syncMetadata: metadata,
    );

    final storedBoat = BoatTrip.fromMap(boat.toMap());
    final storedTrail = Trail.fromMap(trail.toMap());
    final storedCraft = Craft.fromMap(craft.toMap());
    final storedMeal = Meal.fromMap(meal.toMap());

    expect(storedBoat.id, 'boat-uuid');
    expect(storedBoat.currentBooked, 8);
    expect(storedTrail.syncMetadata.ownerUserId, 'provider-1');
    expect(storedTrail.syncMetadata.serverId, 'remote-99');
    expect(storedCraft.syncMetadata.version, 3);
    expect(storedCraft.syncMetadata.status, CatalogSyncStatus.synced);
    expect(storedMeal.reservedPortions, 4);
    expect(storedMeal.syncMetadata.publicationState, 'published');
  });
}
