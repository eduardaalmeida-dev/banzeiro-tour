import '../../data/local/local_database.dart';
import '../../data/repositories/offline_sync_repositories.dart';
import '../../domain/offline_sync/catalog_remote_client.dart';
import '../../domain/offline_sync/offline_models.dart';
import 'remote_catalog_api.dart';

class SyncDispatchResult {
  const SyncDispatchResult({
    required this.synchronized,
    required this.failed,
    required this.conflicts,
  });

  final int synchronized;
  final int failed;
  final int conflicts;
}

class SyncDispatcher {
  SyncDispatcher({
    required this.database,
    required this.outbox,
    required this.pendingMedia,
    required this.remote,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final LocalDatabase database;
  final SyncOutboxRepository outbox;
  final PendingMediaRepository pendingMedia;
  final CatalogRemoteClient remote;
  final DateTime Function() _clock;

  Future<SyncDispatchResult> dispatch(String ownerUserId) async {
    var synchronized = 0;
    var failed = 0;
    var conflicts = 0;
    final operations = await outbox.listReady(ownerUserId, _clock());

    for (final operation in operations) {
      await outbox.save(
        operation.copyWith(status: OutboxStatus.syncing, lastError: null),
      );
      try {
        if (operation.kind == SyncOperationKind.upsertCatalog) {
          final canonical = await remote.upsertCatalog(
            operation.resourceType,
            clientUuid: operation.resourceId,
            payload: operation.payload,
            version: _version(operation.payload),
          );
          await _storeCanonicalCatalog(operation, canonical);
        } else {
          await _sendMedia(operation);
        }
        await outbox.remove(operation.id);
        synchronized++;
      } on RemoteConflictException catch (error) {
        await _storeConflict(operation, error.current);
        await outbox.save(
          operation.copyWith(
            status: OutboxStatus.conflict,
            lastError: 'Alterado em outro dispositivo.',
          ),
        );
        conflicts++;
      } on Object catch (error) {
        final attempts = operation.attemptCount + 1;
        await _markCatalogFailure(operation, error.toString());
        await outbox.save(
          operation.copyWith(
            status: OutboxStatus.failed,
            attemptCount: attempts,
            nextAttemptAt: _clock().add(_backoff(attempts)),
            lastError: error.toString(),
          ),
        );
        failed++;
      }
    }

    return SyncDispatchResult(
      synchronized: synchronized,
      failed: failed,
      conflicts: conflicts,
    );
  }

  Future<void> _storeCanonicalCatalog(
    SyncOperation operation,
    Map<String, dynamic> canonical,
  ) async {
    final remoteData = canonical['data'];
    final catalog = _catalogBox(operation.resourceType);
    final current = catalog.get(operation.resourceId);
    final local = current is Map
        ? Map<String, dynamic>.from(current)
        : Map<String, dynamic>.from(operation.payload);
    await catalog.put(operation.resourceId, {
      ...local,
      if (remoteData is Map) ...Map<String, dynamic>.from(remoteData),
      'id': operation.resourceId,
      'owner_user_id': operation.ownerUserId,
      'server_id': '${canonical['id'] ?? ''}',
      'version': _version(canonical),
      'publication_state': canonical['publication_state'] ?? 'published',
      'sync_status': 'synced',
      'legacy_unowned': false,
      if (canonical['updated_at'] != null)
        'updated_at': canonical['updated_at'],
    });
  }

  Future<void> _sendMedia(SyncOperation operation) async {
    final mediaId = operation.payload['media_id']?.toString();
    final raw = mediaId == null ? null : database.pendingMedia.get(mediaId);
    if (raw is! Map) {
      throw StateError('A mídia pendente não está disponível no dispositivo.');
    }
    final media = PendingMedia.fromMap(raw);
    final uploaded = await remote.uploadMedia(media);
    await pendingMedia.markUploaded(media.id);

    if (operation.resourceType == CatalogResourceType.crafts &&
        uploaded['url'] is String) {
      final catalog = _catalogBox(operation.resourceType);
      final current = catalog.get(operation.resourceId);
      if (current is Map) {
        await catalog.put(operation.resourceId, {
          ...Map<String, dynamic>.from(current),
          'photo_path': uploaded['url'],
        });
      }
    }
  }

  Future<void> _markCatalogFailure(
    SyncOperation operation,
    String message,
  ) async {
    if (operation.kind != SyncOperationKind.upsertCatalog) {
      return;
    }
    final catalog = _catalogBox(operation.resourceType);
    final current = catalog.get(operation.resourceId);
    if (current is! Map) {
      return;
    }
    await catalog.put(operation.resourceId, {
      ...Map<String, dynamic>.from(current),
      'sync_status': 'failed',
      'sync_error': message,
    });
  }

  Future<void> _storeConflict(
    SyncOperation operation,
    Map<String, dynamic> remote,
  ) async {
    final catalog = _catalogBox(operation.resourceType);
    final current = catalog.get(operation.resourceId);
    if (current is! Map) {
      return;
    }
    await catalog.put(operation.resourceId, {
      ...Map<String, dynamic>.from(current),
      'sync_status': 'conflict',
      'sync_conflict_local': operation.payload,
      'sync_conflict_remote': remote,
    });
  }

  dynamic _catalogBox(CatalogResourceType type) => switch (type) {
    CatalogResourceType.boatTrips => database.boatTrips,
    CatalogResourceType.trails => database.trails,
    CatalogResourceType.crafts => database.crafts,
    CatalogResourceType.meals => database.meals,
  };

  int _version(Map<dynamic, dynamic> data) => switch (data['version']) {
    int value => value,
    num value => value.toInt(),
    String value => int.tryParse(value) ?? 0,
    _ => 0,
  };

  Duration _backoff(int attempts) {
    final seconds = 1 << (attempts - 1).clamp(0, 8);
    return Duration(seconds: seconds);
  }
}
