import 'dart:typed_data';

import '../../domain/provider_catalog/models.dart';
import '../local/local_database.dart';
import 'offline_sync_repositories.dart';
import 'catalog_image_repositories.dart';

abstract interface class BoatTripRepository {
  Future<List<BoatTrip>> list();
  Future<void> save(BoatTrip trip);
}

abstract interface class TrailRepository {
  Future<List<Trail>> list();
  Future<void> save(Trail trail);
}

abstract interface class CraftRepository {
  Future<List<Craft>> list();
  Future<void> save(Craft craft);
  Future<Craft?> updateQuantity(String id, int quantity);
}

abstract interface class MealRepository {
  Future<List<Meal>> list();
  Future<void> save(Meal meal);
  Future<Meal?> updateReservedPortions(String id, int reservedPortions);
}

abstract interface class CraftImageRepository {
  Future<String> save(String craftId, Uint8List bytes);
  Future<Uint8List?> read(String photoPath);
}

class HiveBoatTripRepository implements BoatTripRepository {
  HiveBoatTripRepository(
    this._database, {
    this.ownerUserId,
    this.offlineCatalog,
  });

  final LocalDatabase _database;
  final String? ownerUserId;
  final OfflineCatalogRepository? offlineCatalog;

  @override
  Future<List<BoatTrip>> list() async => _records(
    _database.boatTrips.toMap().entries,
    (map, id) => BoatTrip.fromMap(map, fallbackId: id),
    ownerUserId,
  );

  @override
  Future<void> save(BoatTrip trip) {
    final scoped = _boatTripWithOwner(trip, ownerUserId);
    if (offlineCatalog != null) {
      return offlineCatalog!.saveBoatTrip(scoped);
    }
    return _database.boatTrips.put(scoped.id, scoped.toMap());
  }
}

class HiveTrailRepository implements TrailRepository {
  HiveTrailRepository(this._database, {this.ownerUserId, this.offlineCatalog});

  final LocalDatabase _database;
  final String? ownerUserId;
  final OfflineCatalogRepository? offlineCatalog;

  @override
  Future<List<Trail>> list() async => _records(
    _database.trails.toMap().entries,
    (map, id) => Trail.fromMap(map, fallbackId: id),
    ownerUserId,
  );

  @override
  Future<void> save(Trail trail) {
    final scoped = _trailWithOwner(trail, ownerUserId);
    if (offlineCatalog != null) {
      return offlineCatalog!.saveTrail(scoped);
    }
    return _database.trails.put(scoped.id, scoped.toMap());
  }
}

class HiveCraftRepository implements CraftRepository {
  HiveCraftRepository(this._database, {this.ownerUserId, this.offlineCatalog});

  final LocalDatabase _database;
  final String? ownerUserId;
  final OfflineCatalogRepository? offlineCatalog;

  @override
  Future<List<Craft>> list() async => _records(
    _database.crafts.toMap().entries,
    (map, id) => Craft.fromMap(map, fallbackId: id),
    ownerUserId,
  );

  @override
  Future<void> save(Craft craft) {
    final scoped = _craftWithOwner(craft, ownerUserId);
    if (offlineCatalog != null) {
      return offlineCatalog!.saveCraft(scoped);
    }
    return _database.crafts.put(scoped.id, scoped.toMap());
  }

  @override
  Future<Craft?> updateQuantity(String id, int quantity) async {
    final raw = _database.crafts.get(
      ownerUserId == null
          ? id
          : privateCatalogKey(_database.crafts, ownerUserId!, id),
    );
    if (raw is! Map) {
      return null;
    }
    if (!_isOwnedBy(raw, ownerUserId)) {
      return null;
    }
    final craft = Craft.fromMap(raw, fallbackId: id).copyWith(
      quantity: quantity < 0 ? 0 : quantity,
      syncMetadata: _pendingSyncMetadata(
        Craft.fromMap(raw, fallbackId: id).syncMetadata,
        ownerUserId,
      ),
    );
    await save(craft);
    return craft;
  }
}

class HiveMealRepository implements MealRepository {
  HiveMealRepository(this._database, {this.ownerUserId, this.offlineCatalog});

  final LocalDatabase _database;
  final String? ownerUserId;
  final OfflineCatalogRepository? offlineCatalog;

  @override
  Future<List<Meal>> list() async => _records(
    _database.meals.toMap().entries,
    (map, id) => Meal.fromMap(map, fallbackId: id),
    ownerUserId,
  );

  @override
  Future<void> save(Meal meal) {
    final scoped = _mealWithOwner(meal, ownerUserId);
    if (offlineCatalog != null) {
      return offlineCatalog!.saveMeal(scoped);
    }
    return _database.meals.put(scoped.id, scoped.toMap());
  }

  @override
  Future<Meal?> updateReservedPortions(String id, int reservedPortions) async {
    final raw = _database.meals.get(
      ownerUserId == null
          ? id
          : privateCatalogKey(_database.meals, ownerUserId!, id),
    );
    if (raw is! Map) {
      return null;
    }
    if (!_isOwnedBy(raw, ownerUserId)) {
      return null;
    }
    final currentMeal = Meal.fromMap(raw, fallbackId: id);
    final meal = currentMeal.copyWith(
      reservedPortions: reservedPortions
          .clamp(0, currentMeal.maxPortions)
          .toInt(),
      syncMetadata: _pendingSyncMetadata(currentMeal.syncMetadata, ownerUserId),
    );
    await save(meal);
    return meal;
  }
}

class HiveCraftImageRepository implements CraftImageRepository {
  HiveCraftImageRepository(this._database, {this.ownerUserId});

  final LocalDatabase _database;
  final String? ownerUserId;

  @override
  Future<String> save(String craftId, Uint8List bytes) async {
    final key = _imageKey(craftId);
    await _database.craftImages.put(key, bytes);
    return CraftImagePath.forCraft(key);
  }

  @override
  Future<Uint8List?> read(String photoPath) async {
    if (!CraftImagePath.isStoredImage(photoPath)) {
      return null;
    }
    final imageId = photoPath.split('/').last;
    if (ownerUserId != null && !imageId.startsWith('$ownerUserId:')) {
      return null;
    }
    final value = _database.craftImages.get(imageId);
    return switch (value) {
      Uint8List value => value,
      List<int> value => Uint8List.fromList(value),
      _ => null,
    };
  }

  String _imageKey(String craftId) =>
      ownerUserId == null ? craftId : '$ownerUserId:$craftId';
}

class ProviderCatalogRepositories {
  const ProviderCatalogRepositories({
    required this.boatTrips,
    required this.trails,
    required this.crafts,
    required this.meals,
    required this.craftImages,
    this.catalogImages,
    this.ownerUserId,
    this.offlineCatalog,
  });

  final BoatTripRepository boatTrips;
  final TrailRepository trails;
  final CraftRepository crafts;
  final MealRepository meals;
  final CraftImageRepository craftImages;
  final CatalogImageRepository? catalogImages;
  final String? ownerUserId;
  final OfflineCatalogRepository? offlineCatalog;

  factory ProviderCatalogRepositories.fromDatabase(
    LocalDatabase database, {
    String? ownerUserId,
  }) {
    final offlineCatalog = ownerUserId == null
        ? null
        : OfflineCatalogRepository(database, ownerUserId: ownerUserId);
    return ProviderCatalogRepositories(
      ownerUserId: ownerUserId,
      offlineCatalog: offlineCatalog,
      catalogImages: ownerUserId == null
          ? null
          : CatalogImageRepository(database, ownerUserId: ownerUserId),
      boatTrips: HiveBoatTripRepository(
        database,
        ownerUserId: ownerUserId,
        offlineCatalog: offlineCatalog,
      ),
      trails: HiveTrailRepository(
        database,
        ownerUserId: ownerUserId,
        offlineCatalog: offlineCatalog,
      ),
      crafts: HiveCraftRepository(
        database,
        ownerUserId: ownerUserId,
        offlineCatalog: offlineCatalog,
      ),
      meals: HiveMealRepository(
        database,
        ownerUserId: ownerUserId,
        offlineCatalog: offlineCatalog,
      ),
      craftImages: HiveCraftImageRepository(database, ownerUserId: ownerUserId),
    );
  }
}

List<T> _records<T>(
  Iterable<MapEntry<dynamic, dynamic>> entries,
  T Function(Map<dynamic, dynamic> map, String id) convert,
  String? ownerUserId,
) => entries
    .where(
      (entry) =>
          entry.value is Map && _isOwnedBy(entry.value as Map, ownerUserId),
    )
    .map(
      (entry) => convert(entry.value as Map<dynamic, dynamic>, '${entry.key}'),
    )
    .toList(growable: false);

bool _isOwnedBy(Map<dynamic, dynamic> record, String? ownerUserId) {
  if (ownerUserId == null) {
    return true;
  }
  return record['owner_user_id']?.toString() == ownerUserId;
}

BoatTrip _boatTripWithOwner(BoatTrip value, String? ownerUserId) =>
    ownerUserId == null
    ? value
    : value.copyWith(
        syncMetadata: value.syncMetadata.copyWith(ownerUserId: ownerUserId),
      );

Trail _trailWithOwner(Trail value, String? ownerUserId) => ownerUserId == null
    ? value
    : value.copyWith(
        syncMetadata: value.syncMetadata.copyWith(ownerUserId: ownerUserId),
      );

Craft _craftWithOwner(Craft value, String? ownerUserId) => ownerUserId == null
    ? value
    : value.copyWith(
        syncMetadata: value.syncMetadata.copyWith(ownerUserId: ownerUserId),
      );

Meal _mealWithOwner(Meal value, String? ownerUserId) => ownerUserId == null
    ? value
    : value.copyWith(
        syncMetadata: value.syncMetadata.copyWith(ownerUserId: ownerUserId),
      );

CatalogSyncMetadata _pendingSyncMetadata(
  CatalogSyncMetadata current,
  String? ownerUserId,
) => current.copyWith(
  ownerUserId: ownerUserId,
  status: CatalogSyncStatus.pending,
  legacyUnowned: false,
);
