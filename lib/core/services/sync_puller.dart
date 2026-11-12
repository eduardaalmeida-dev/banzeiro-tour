import '../../data/local/local_database.dart';
import '../../data/repositories/offline_sync_repositories.dart';
import '../../domain/offline_sync/catalog_remote_client.dart';
import '../../domain/offline_sync/offline_models.dart';

class SyncPullResult {
  const SyncPullResult({
    this.profileUpdated = false,
    this.catalogUpdated = 0,
    this.catalogSkipped = 0,
    this.publicExperiencesUpdated = 0,
    this.nextCursor,
  });

  final bool profileUpdated;
  final int catalogUpdated;
  final int catalogSkipped;
  final int publicExperiencesUpdated;
  final String? nextCursor;
}

class SyncPuller {
  SyncPuller({
    required this.database,
    required this.repositories,
    required this.remote,
  });

  final LocalDatabase database;
  final OfflineSyncRepositories repositories;
  final CatalogRemoteClient remote;

  Future<SyncPullResult> pullProfile() async {
    final profile = await remote.profile();
    await repositories.profiles.save(profile);
    await repositories.metadata.saveCursor(
      profile.id,
      'profile',
      (profile.updatedAt ?? DateTime.now().toUtc()).toIso8601String(),
    );
    return const SyncPullResult(profileUpdated: true);
  }

  Future<SyncPullResult> pullOwnCatalog(
    String ownerUserId, {
    Iterable<CatalogResourceType>? resourceTypes,
  }) async {
    var updated = 0;
    var skipped = 0;
    for (final resourceType in resourceTypes ?? CatalogResourceType.values) {
      final scope = 'catalog:${resourceType.storageBox}';
      final cursor = await repositories.metadata.cursor(ownerUserId, scope);
      final remotePage = await remote.ownCatalog(resourceType, cursor: cursor);
      final box = _catalogBox(resourceType);
      for (final remoteItem in remotePage.items) {
        final clientUuid = remoteItem['client_uuid']?.toString();
        final data = remoteItem['data'];
        if (clientUuid == null || clientUuid.isEmpty || data is! Map) {
          continue;
        }
        final current = box.get(clientUuid);
        if (current is Map && _hasUnsyncedLocalChanges(current)) {
          skipped++;
          continue;
        }
        await box.put(clientUuid, {
          ...Map<String, dynamic>.from(data),
          'id': clientUuid,
          'owner_user_id': ownerUserId,
          'server_id': '${remoteItem['id'] ?? ''}',
          'version': _version(remoteItem['version']),
          'publication_state': remoteItem['publication_state'] ?? 'published',
          'sync_status': 'synced',
          'legacy_unowned': false,
          if (remoteItem['updated_at'] != null)
            'updated_at': remoteItem['updated_at'],
        });
        updated++;
      }
      await repositories.metadata.saveCursor(
        ownerUserId,
        scope,
        remotePage.nextCursor,
      );
    }
    return SyncPullResult(catalogUpdated: updated, catalogSkipped: skipped);
  }

  Future<SyncPullResult> pullPublicExperiences(
    String ownerUserId, {
    String? category,
    String? query,
  }) async {
    final scope = _publicScope(category, query);
    final cursor = await repositories.metadata.cursor(ownerUserId, scope);
    final page = await remote.publicExperiences(
      category: category,
      query: query,
      cursor: cursor,
    );
    await repositories.publicExperiences.savePage(page.items);
    await repositories.metadata.saveCursor(ownerUserId, scope, page.nextCursor);
    return SyncPullResult(
      publicExperiencesUpdated: page.items.length,
      nextCursor: page.nextCursor,
    );
  }

  dynamic _catalogBox(CatalogResourceType type) => switch (type) {
    CatalogResourceType.boatTrips => database.boatTrips,
    CatalogResourceType.trails => database.trails,
    CatalogResourceType.crafts => database.crafts,
    CatalogResourceType.meals => database.meals,
  };

  bool _hasUnsyncedLocalChanges(Map<dynamic, dynamic> item) {
    final status = item['sync_status']?.toString();
    return status == 'pending' ||
        status == 'syncing' ||
        status == 'failed' ||
        status == 'conflict';
  }

  int _version(Object? value) => switch (value) {
    int value => value,
    num value => value.toInt(),
    String value => int.tryParse(value) ?? 0,
    _ => 0,
  };

  String _publicScope(String? category, String? query) =>
      'public:${category ?? ''}:${query ?? ''}';
}
