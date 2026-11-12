import '../../domain/offline_sync/offline_models.dart';
import '../../domain/provider_catalog/models.dart';
import '../local/local_database.dart';

class OfflineSyncRepositories {
  const OfflineSyncRepositories({
    required this.profiles,
    required this.publicExperiences,
    required this.outbox,
    required this.metadata,
    required this.pendingMedia,
  });

  final AuthenticatedProfileRepository profiles;
  final PublicExperienceRepository publicExperiences;
  final SyncOutboxRepository outbox;
  final SyncMetadataRepository metadata;
  final PendingMediaRepository pendingMedia;

  factory OfflineSyncRepositories.fromDatabase(LocalDatabase database) =>
      OfflineSyncRepositories(
        profiles: HiveAuthenticatedProfileRepository(database),
        publicExperiences: HivePublicExperienceRepository(database),
        outbox: HiveSyncOutboxRepository(database),
        metadata: HiveSyncMetadataRepository(database),
        pendingMedia: HivePendingMediaRepository(database),
      );
}

abstract interface class AuthenticatedProfileRepository {
  Future<AuthenticatedProfile?> read(String userId);
  Future<AuthenticatedProfile?> readActive();
  Future<void> save(AuthenticatedProfile profile);
}

class HiveAuthenticatedProfileRepository
    implements AuthenticatedProfileRepository {
  HiveAuthenticatedProfileRepository(this._database);

  final LocalDatabase _database;

  @override
  Future<AuthenticatedProfile?> read(String userId) async {
    final raw = _database.profiles.get(userId);
    return raw is Map ? AuthenticatedProfile.fromMap(raw) : null;
  }

  @override
  Future<AuthenticatedProfile?> readActive() async {
    final userId = _database.syncMeta.get(_activeProfileKey) as String?;
    return userId == null ? null : read(userId);
  }

  @override
  Future<void> save(AuthenticatedProfile profile) async {
    await _database.profiles.put(profile.id, profile.toMap());
    await _database.syncMeta.put(_activeProfileKey, profile.id);
  }

  static const _activeProfileKey = 'active_profile_id';
}

abstract interface class PublicExperienceRepository {
  Future<List<PublicExperience>> list({String? category, String? query});
  Future<void> savePage(Iterable<PublicExperience> experiences);
}

class HivePublicExperienceRepository implements PublicExperienceRepository {
  HivePublicExperienceRepository(this._database);

  final LocalDatabase _database;

  @override
  Future<List<PublicExperience>> list({String? category, String? query}) async {
    final normalizedCategory = category?.trim();
    final normalizedQuery = query?.trim().toLowerCase();
    return _database.publicExperiences
        .toMap()
        .values
        .whereType<Map>()
        .map(PublicExperience.fromMap)
        .where(
          (experience) =>
              normalizedCategory == null ||
              normalizedCategory.isEmpty ||
              experience.category == normalizedCategory,
        )
        .where(
          (experience) =>
              normalizedQuery == null ||
              normalizedQuery.isEmpty ||
              '${experience.title} ${experience.providerName} ${experience.subtitle ?? ''}'
                  .toLowerCase()
                  .contains(normalizedQuery),
        )
        .toList(growable: false);
  }

  @override
  Future<void> savePage(Iterable<PublicExperience> experiences) async {
    for (final experience in experiences) {
      await _database.publicExperiences.put(experience.id, experience.toMap());
    }
  }
}

abstract interface class SyncOutboxRepository {
  Future<void> save(SyncOperation operation);
  Future<SyncOperation?> findPendingForResource({
    required String ownerUserId,
    required CatalogResourceType resourceType,
    required String resourceId,
    required SyncOperationKind kind,
  });
  Future<List<SyncOperation>> listReady(String ownerUserId, DateTime now);
  Future<void> remove(String operationId);
}

class HiveSyncOutboxRepository implements SyncOutboxRepository {
  HiveSyncOutboxRepository(this._database);

  final LocalDatabase _database;

  @override
  Future<void> save(SyncOperation operation) =>
      _database.syncOutbox.put(operation.id, operation.toMap());

  @override
  Future<SyncOperation?> findPendingForResource({
    required String ownerUserId,
    required CatalogResourceType resourceType,
    required String resourceId,
    required SyncOperationKind kind,
  }) async {
    for (final raw in _database.syncOutbox.toMap().values) {
      if (raw is! Map) {
        continue;
      }
      final operation = SyncOperation.fromMap(raw);
      if (operation.ownerUserId == ownerUserId &&
          operation.resourceType == resourceType &&
          operation.resourceId == resourceId &&
          operation.kind == kind &&
          operation.status != OutboxStatus.synced) {
        return operation;
      }
    }
    return null;
  }

  @override
  Future<List<SyncOperation>> listReady(
    String ownerUserId,
    DateTime now,
  ) async =>
      _database.syncOutbox
          .toMap()
          .values
          .whereType<Map>()
          .map(SyncOperation.fromMap)
          .where(
            (operation) =>
                operation.ownerUserId == ownerUserId &&
                (operation.status == OutboxStatus.pending ||
                    operation.status == OutboxStatus.failed) &&
                (operation.nextAttemptAt == null ||
                    !operation.nextAttemptAt!.isAfter(now)),
          )
          .toList()
        ..sort((first, second) {
          final resource = first.resourceType.index.compareTo(
            second.resourceType.index,
          );
          return resource == 0
              ? first.createdAt.compareTo(second.createdAt)
              : resource;
        });

  @override
  Future<void> remove(String operationId) =>
      _database.syncOutbox.delete(operationId);
}

abstract interface class SyncMetadataRepository {
  Future<String?> cursor(String ownerUserId, String scope);
  Future<void> saveCursor(String ownerUserId, String scope, String? cursor);
}

class HiveSyncMetadataRepository implements SyncMetadataRepository {
  HiveSyncMetadataRepository(this._database);

  final LocalDatabase _database;

  @override
  Future<String?> cursor(String ownerUserId, String scope) async =>
      _database.syncMeta.get(_key(ownerUserId, scope)) as String?;

  @override
  Future<void> saveCursor(
    String ownerUserId,
    String scope,
    String? cursor,
  ) async {
    final key = _key(ownerUserId, scope);
    if (cursor == null || cursor.isEmpty) {
      await _database.syncMeta.delete(key);
      return;
    }
    await _database.syncMeta.put(key, cursor);
  }

  String _key(String ownerUserId, String scope) => '$ownerUserId:$scope';
}

abstract interface class PendingMediaRepository {
  Future<void> save(PendingMedia media);
  Future<List<PendingMedia>> forResource({
    required String ownerUserId,
    required CatalogResourceType resourceType,
    required String resourceId,
  });
  Future<void> markUploaded(String mediaId);
}

class HivePendingMediaRepository implements PendingMediaRepository {
  HivePendingMediaRepository(this._database);

  final LocalDatabase _database;

  @override
  Future<void> save(PendingMedia media) {
    if (media.ownerUserId.trim().isEmpty) {
      throw ArgumentError.value(
        media.ownerUserId,
        'ownerUserId',
        'Mídia pendente exige proprietário.',
      );
    }
    return _database.pendingMedia.put(media.id, media.toMap());
  }

  @override
  Future<List<PendingMedia>> forResource({
    required String ownerUserId,
    required CatalogResourceType resourceType,
    required String resourceId,
  }) async => _database.pendingMedia
      .toMap()
      .values
      .whereType<Map>()
      .map(PendingMedia.fromMap)
      .where(
        (media) =>
            media.ownerUserId == ownerUserId &&
            media.resourceType == resourceType &&
            media.resourceId == resourceId,
      )
      .toList(growable: false);

  @override
  Future<void> markUploaded(String mediaId) async {
    final raw = _database.pendingMedia.get(mediaId);
    if (raw is! Map) {
      return;
    }
    final media = PendingMedia.fromMap(raw);
    await _database.pendingMedia.put(mediaId, {
      ...media.toMap(),
      'uploaded': true,
    });
  }
}

class OfflineCatalogRepository {
  OfflineCatalogRepository(this._database, {required this.ownerUserId})
    : _outbox = HiveSyncOutboxRepository(_database);

  final LocalDatabase _database;
  final String ownerUserId;
  final HiveSyncOutboxRepository _outbox;

  Future<BoatTrip> saveBoatTrip(BoatTrip trip) async {
    final stored = BoatTrip.fromMap(
      await _saveAndQueue(CatalogResourceType.boatTrips, trip.id, trip.toMap()),
      fallbackId: trip.id,
    );
    return stored;
  }

  Future<Trail> saveTrail(Trail trail) async {
    final stored = Trail.fromMap(
      await _saveAndQueue(CatalogResourceType.trails, trail.id, trail.toMap()),
      fallbackId: trail.id,
    );
    return stored;
  }

  Future<Craft> saveCraft(Craft craft) async {
    final stored = Craft.fromMap(
      await _saveAndQueue(CatalogResourceType.crafts, craft.id, craft.toMap()),
      fallbackId: craft.id,
    );
    return stored;
  }

  Future<Meal> saveMeal(Meal meal) async {
    final stored = Meal.fromMap(
      await _saveAndQueue(CatalogResourceType.meals, meal.id, meal.toMap()),
      fallbackId: meal.id,
    );
    return stored;
  }

  Future<Map<String, dynamic>> _saveAndQueue(
    CatalogResourceType resourceType,
    String resourceId,
    Map<String, dynamic> value,
  ) async {
    if (ownerUserId.trim().isEmpty || value['legacy_unowned'] == true) {
      throw StateError(
        'Registros sem proprietário não podem ser sincronizados.',
      );
    }
    final catalog = _catalogBox(resourceType);
    final previousCatalog = catalog.get(resourceId);
    final previousOperation = await _outbox.findPendingForResource(
      ownerUserId: ownerUserId,
      resourceType: resourceType,
      resourceId: resourceId,
      kind: SyncOperationKind.upsertCatalog,
    );
    final pendingValue = {
      ...value,
      'owner_user_id': ownerUserId,
      'sync_status': 'pending',
      'legacy_unowned': false,
    };
    final operation = SyncOperation(
      id: previousOperation?.id ?? createSyncId('catalog'),
      ownerUserId: ownerUserId,
      resourceType: resourceType,
      resourceId: resourceId,
      kind: SyncOperationKind.upsertCatalog,
      payload: pendingValue,
      createdAt: previousOperation?.createdAt ?? DateTime.now().toUtc(),
      status: OutboxStatus.pending,
    );

    try {
      await catalog.put(resourceId, pendingValue);
      await _outbox.save(operation);
      return Map<String, dynamic>.from(pendingValue);
    } catch (_) {
      await _restore(catalog, resourceId, previousCatalog);
      if (previousOperation == null) {
        await _outbox.remove(operation.id);
      } else {
        await _outbox.save(previousOperation);
      }
      rethrow;
    }
  }

  Future<void> queuePendingMedia(PendingMedia media) async {
    if (media.ownerUserId != ownerUserId || media.ownerUserId.trim().isEmpty) {
      throw StateError('A mídia precisa pertencer à conta atual.');
    }
    final previousMedia = _database.pendingMedia.get(media.id);
    final previousOperation = await _outbox.findPendingForResource(
      ownerUserId: ownerUserId,
      resourceType: media.resourceType,
      resourceId: media.resourceId,
      kind: SyncOperationKind.uploadMedia,
    );
    final operation = SyncOperation(
      id: previousOperation?.id ?? createSyncId('media'),
      ownerUserId: ownerUserId,
      resourceType: media.resourceType,
      resourceId: media.resourceId,
      kind: SyncOperationKind.uploadMedia,
      payload: {'media_id': media.id},
      createdAt: previousOperation?.createdAt ?? DateTime.now().toUtc(),
      status: OutboxStatus.pending,
    );

    try {
      await _database.pendingMedia.put(media.id, media.toMap());
      await _outbox.save(operation);
    } catch (_) {
      await _restore(_database.pendingMedia, media.id, previousMedia);
      if (previousOperation == null) {
        await _outbox.remove(operation.id);
      } else {
        await _outbox.save(previousOperation);
      }
      rethrow;
    }
  }

  dynamic _catalogBox(CatalogResourceType type) => switch (type) {
    CatalogResourceType.boatTrips => _database.boatTrips,
    CatalogResourceType.trails => _database.trails,
    CatalogResourceType.crafts => _database.crafts,
    CatalogResourceType.meals => _database.meals,
  };

  Future<void> _restore(dynamic box, String key, dynamic value) =>
      value == null ? box.delete(key) : box.put(key, value);
}
