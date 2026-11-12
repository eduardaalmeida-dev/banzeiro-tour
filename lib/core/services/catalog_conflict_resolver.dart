import '../../data/local/local_database.dart';
import '../../domain/offline_sync/offline_models.dart';

class CatalogConflictResolver {
  CatalogConflictResolver(this.database);

  final LocalDatabase database;

  Future<void> discardLocalChange(
    CatalogResourceType resourceType,
    String resourceId,
  ) async {
    final box = _catalogBox(resourceType);
    final current = box.get(resourceId);
    if (current is! Map || current['sync_conflict_remote'] is! Map) {
      return;
    }
    final remote = Map<String, dynamic>.from(
      current['sync_conflict_remote'] as Map,
    );
    final data = remote['data'];
    await box.put(resourceId, {
      if (data is Map) ...Map<String, dynamic>.from(data),
      'id': resourceId,
      'owner_user_id': current['owner_user_id'],
      'server_id': '${remote['id'] ?? current['server_id'] ?? ''}',
      'version': _version(remote['version']),
      'publication_state': remote['publication_state'] ?? 'published',
      'sync_status': 'synced',
      'legacy_unowned': false,
    });
    await _removeConflictOperations(
      resourceType,
      resourceId,
      current['owner_user_id']?.toString(),
    );
  }

  Future<void> keepLocalDraft(
    CatalogResourceType resourceType,
    String resourceId,
  ) async {
    final box = _catalogBox(resourceType);
    final current = box.get(resourceId);
    if (current is! Map || current['sync_conflict_local'] is! Map) {
      return;
    }
    final local = Map<String, dynamic>.from(
      current['sync_conflict_local'] as Map,
    );
    final remote = current['sync_conflict_remote'];
    await box.put(resourceId, {
      ...local,
      'id': resourceId,
      'owner_user_id': current['owner_user_id'],
      'publication_state': 'draft',
      'sync_status': 'draft',
      if (remote is Map)
        'sync_conflict_remote': Map<String, dynamic>.from(remote),
    });
    await _removeConflictOperations(
      resourceType,
      resourceId,
      current['owner_user_id']?.toString(),
    );
  }

  Future<void> _removeConflictOperations(
    CatalogResourceType resourceType,
    String resourceId,
    String? ownerUserId,
  ) async {
    final records = database.syncOutbox.toMap().entries.toList(growable: false);
    for (final entry in records) {
      if (entry.value is! Map) {
        continue;
      }
      final operation = SyncOperation.fromMap(entry.value as Map);
      if (operation.ownerUserId == ownerUserId &&
          operation.resourceType == resourceType &&
          operation.resourceId == resourceId &&
          operation.status == OutboxStatus.conflict) {
        await database.syncOutbox.delete(entry.key);
      }
    }
  }

  dynamic _catalogBox(CatalogResourceType type) => switch (type) {
    CatalogResourceType.boatTrips => database.boatTrips,
    CatalogResourceType.trails => database.trails,
    CatalogResourceType.crafts => database.crafts,
    CatalogResourceType.meals => database.meals,
  };

  int _version(Object? value) => switch (value) {
    int value => value,
    num value => value.toInt(),
    String value => int.tryParse(value) ?? 0,
    _ => 0,
  };
}
