import 'dart:async';
import 'dart:convert';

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
  Future<void> _imageSync = Future.value();
  final Map<String, int> _publicGenerations = {};

  Future<void> waitForPublicImages() => _imageSync;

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
    bool Function()? isCurrentSession,
  }) async {
    var updated = 0;
    var skipped = 0;
    for (final resourceType in resourceTypes ?? CatalogResourceType.values) {
      if (isCurrentSession?.call() == false) break;
      final scope = 'catalog:${resourceType.storageBox}';
      final cursor = await repositories.metadata.cursor(ownerUserId, scope);
      final remotePage = await remote.ownCatalog(resourceType, cursor: cursor);
      if (isCurrentSession?.call() == false) break;
      final box = _catalogBox(resourceType);
      for (final remoteItem in remotePage.items) {
        if (isCurrentSession?.call() == false) break;
        final clientUuid = remoteItem['client_uuid']?.toString();
        final data = remoteItem['data'];
        if (clientUuid == null || clientUuid.isEmpty || data is! Map) {
          continue;
        }
        final key = privateCatalogKey(box, ownerUserId, clientUuid);
        final current = box.get(key);
        if (current is Map && _hasUnsyncedLocalChanges(current)) {
          skipped++;
          continue;
        }
        await box.put(key, {
          ...Map<String, dynamic>.from(data),
          if (current is Map && current['local_cover_path'] != null)
            'local_cover_path': current['local_cover_path'],
          if (current is Map && current['local_revision'] != null)
            'local_revision': current['local_revision'],
          'id': clientUuid,
          'owner_user_id': ownerUserId,
          'server_id': '${remoteItem['id'] ?? ''}',
          if (remoteItem['public_id'] != null)
            'public_id': remoteItem['public_id'],
          'version': _version(remoteItem['version']),
          'publication_state': remoteItem['publication_state'] ?? 'published',
          'sync_status': 'synced',
          'legacy_unowned': false,
          if (remoteItem['updated_at'] != null)
            'updated_at': remoteItem['updated_at'],
        });
        updated++;
      }
      if (isCurrentSession?.call() == false) break;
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
    String? localityId,
    String? category,
    String? query,
    bool loadMore = false,
  }) async {
    final scope = publicScope(
      category: category,
      query: query,
      localityId: localityId,
    );
    final generation = (_publicGenerations[scope] ?? 0) + 1;
    _publicGenerations[scope] = generation;
    final cursor = loadMore
        ? await repositories.metadata.cursor(ownerUserId, scope)
        : null;
    final page = await remote.publicExperiences(
      localityId: localityId,
      category: category,
      query: query,
      cursor: cursor,
    );
    await repositories.publicExperiences.savePage(page.items);
    _imageSync = _imageSync.then((_) => _downloadImages(page.items));
    unawaited(_imageSync);
    if (_publicGenerations[scope] == generation) {
      await repositories.metadata.saveCursor(
        ownerUserId,
        scope,
        page.nextCursor,
      );
    }
    return SyncPullResult(
      publicExperiencesUpdated: page.items.length,
      nextCursor: page.nextCursor,
    );
  }

  Future<void> _downloadImages(List<PublicExperience> items) async {
    final imageRemote = remote;
    final images = repositories.publicImages;
    if (imageRemote is PublicCoverRemoteClient && images != null) {
      for (final item in items) {
        final revision = item.imageRevision;
        final url = item.imageUrl;
        if (revision == null || url == null) {
          continue;
        }
        try {
          if (await images.read(item.id, revision) != null) continue;
          final current = await repositories.publicExperiences.findById(
            item.id,
          );
          if (current?.imageRevision != revision) continue;
          final bytes = await (imageRemote as PublicCoverRemoteClient)
              .downloadPublicCover(url);
          if ((await repositories.publicExperiences.findById(item.id))
                  ?.imageRevision ==
              revision) {
            await images.save(item.id, revision, bytes);
          }
        } catch (_) {
          // Text is already durable; a later sync can retry the image independently.
        }
      }
    }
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

  static String publicScope({
    String? category,
    String? query,
    String? localityId,
  }) => localityId == null
      ? 'public:${category ?? ''}:${query ?? ''}'
      : 'public:v2:${jsonEncode([localityId, category ?? '', query ?? ''])}';
}
