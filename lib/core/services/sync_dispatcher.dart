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

  Future<SyncDispatchResult> dispatch(
    String ownerUserId, {
    bool Function()? isCurrentSession,
  }) async {
    var synchronized = 0;
    var failed = 0;
    var conflicts = 0;
    final operations = await outbox.listReady(ownerUserId, _clock());

    for (final queued in operations) {
      if (isCurrentSession?.call() == false) break;
      final rawOperation = database.syncOutbox.get(queued.id);
      if (rawOperation is! Map) continue;
      final operation = SyncOperation.fromMap(rawOperation);
      if (operation.ownerUserId != ownerUserId) continue;
      if (operation.kind == SyncOperationKind.uploadMedia &&
          !await _mediaReady(operation)) {
        continue;
      }
      await outbox.save(
        operation.copyWith(status: OutboxStatus.syncing, lastError: null),
      );
      try {
        if (isCurrentSession?.call() == false) {
          await outbox.save(operation.copyWith(status: OutboxStatus.pending));
          break;
        }
        if (operation.kind == SyncOperationKind.upsertCatalog) {
          final canonical = await remote.upsertCatalog(
            operation.resourceType,
            clientUuid: operation.resourceId,
            payload: operation.payload,
            version: _version(operation.payload),
          );
          if (isCurrentSession?.call() == false) {
            await outbox.save(operation.copyWith(status: OutboxStatus.pending));
            break;
          }
          await _storeCanonicalCatalog(operation, canonical);
        } else {
          await _sendMedia(operation, isCurrentSession: isCurrentSession);
        }
        await outbox.remove(operation.id);
        synchronized++;
      } on _SessionChanged {
        await outbox.save(operation.copyWith(status: OutboxStatus.pending));
        break;
      } on RemoteConflictException catch (error) {
        if (isCurrentSession?.call() == false) {
          await outbox.save(operation.copyWith(status: OutboxStatus.pending));
          break;
        }
        await _storeConflict(operation, error.current);
        await outbox.save(
          operation.copyWith(
            status: OutboxStatus.conflict,
            lastError: 'Alterado em outro dispositivo.',
          ),
        );
        conflicts++;
      } on Object catch (error) {
        if (isCurrentSession?.call() == false) {
          await outbox.save(operation.copyWith(status: OutboxStatus.pending));
          break;
        }
        final attempts = operation.attemptCount + 1;
        final message = _errorMessage(error);
        await _markCatalogFailure(operation, message);
        await outbox.save(
          operation.copyWith(
            status: OutboxStatus.failed,
            attemptCount: attempts,
            nextAttemptAt:
                error is RemoteApiException && error.statusCode == 422
                ? DateTime.utc(9999)
                : _clock().add(_backoff(attempts)),
            lastError: message,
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
    final key = privateCatalogKey(
      catalog,
      operation.ownerUserId,
      operation.resourceId,
    );
    final current = catalog.get(key);
    final local = current is Map
        ? Map<String, dynamic>.from(current)
        : Map<String, dynamic>.from(operation.payload);
    final newer = _revision(local) != _revision(operation.payload);
    final replayNeedsPatch =
        operation.kind == SyncOperationKind.upsertCatalog &&
        _version(operation.payload) == 0 &&
        remoteData is Map &&
        _different(operation.payload, remoteData);
    var hasPending = newer || replayNeedsPatch;
    for (final raw in database.syncOutbox.values.whereType<Map>()) {
      final pending = SyncOperation.fromMap(raw);
      if (pending.ownerUserId != operation.ownerUserId ||
          pending.resourceType != operation.resourceType ||
          pending.resourceId != operation.resourceId ||
          pending.id == operation.id) {
        continue;
      }
      hasPending = true;
    }
    await catalog.put(key, {
      ...local,
      if (!newer && !replayNeedsPatch && remoteData is Map)
        ...Map<String, dynamic>.from(remoteData),
      if (local['local_cover_path'] != null)
        'local_cover_path': local['local_cover_path'],
      'id': operation.resourceId,
      'owner_user_id': operation.ownerUserId,
      'server_id': '${canonical['id'] ?? ''}',
      'version': _version(canonical),
      'publication_state': canonical['publication_state'] ?? 'published',
      if (canonical['public_id'] != null) 'public_id': canonical['public_id'],
      'sync_status': hasPending ? 'pending' : 'synced',
      'legacy_unowned': false,
      if (canonical['updated_at'] != null)
        'updated_at': canonical['updated_at'],
    });
    var foundSuccessor = false;
    for (final raw in database.syncOutbox.values.whereType<Map>().toList()) {
      final next = SyncOperation.fromMap(raw);
      if (next.id == operation.id ||
          next.ownerUserId != operation.ownerUserId ||
          next.resourceType != operation.resourceType ||
          next.resourceId != operation.resourceId ||
          next.kind != SyncOperationKind.upsertCatalog ||
          next.status == OutboxStatus.syncing ||
          next.status == OutboxStatus.conflict) {
        continue;
      }
      foundSuccessor = true;
      await outbox.save(
        next.copyWith(
          payload: {
            ...next.payload,
            'version': _version(canonical),
            'server_id': '${canonical['id'] ?? ''}',
          },
        ),
      );
    }
    if (replayNeedsPatch && !foundSuccessor) {
      await outbox.save(
        SyncOperation(
          id: createSyncId('reconcile'),
          ownerUserId: operation.ownerUserId,
          resourceType: operation.resourceType,
          resourceId: operation.resourceId,
          kind: SyncOperationKind.upsertCatalog,
          payload: {...local, 'version': _version(canonical)},
          createdAt: _clock(),
        ),
      );
    }
  }

  Future<bool> _mediaReady(SyncOperation operation) async {
    final dependency = operation.payload['depends_on'];
    if (dependency != null && database.syncOutbox.containsKey(dependency)) {
      return false;
    }
    final pending = await outbox.findPendingForResource(
      ownerUserId: operation.ownerUserId,
      resourceType: operation.resourceType,
      resourceId: operation.resourceId,
      kind: SyncOperationKind.upsertCatalog,
    );
    if (pending != null) return false;
    final catalog = _catalogBox(operation.resourceType);
    final raw = catalog.get(
      privateCatalogKey(catalog, operation.ownerUserId, operation.resourceId),
    );
    return raw is Map &&
        raw['owner_user_id']?.toString() == operation.ownerUserId &&
        _version(raw) > 0;
  }

  Future<void> _sendMedia(
    SyncOperation operation, {
    bool Function()? isCurrentSession,
  }) async {
    final mediaId = operation.payload['media_id']?.toString();
    final raw = mediaId == null ? null : database.pendingMedia.get(mediaId);
    if (raw is! Map) {
      throw StateError('A mídia pendente não está disponível no dispositivo.');
    }
    final media = PendingMedia.fromMap(raw);
    if (media.ownerUserId != operation.ownerUserId ||
        media.resourceType != operation.resourceType ||
        media.resourceId != operation.resourceId) {
      throw StateError('A mídia não pertence à oferta e à conta atual.');
    }
    final catalog = _catalogBox(operation.resourceType);
    final key = privateCatalogKey(
      catalog,
      operation.ownerUserId,
      operation.resourceId,
    );
    final current = catalog.get(key);
    if (current is! Map) throw StateError('Oferta não confirmada.');
    final uploaded = await remote.uploadMedia(
      PendingMedia.fromMap({
        ...media.toMap(),
        'item_version': _version(current),
      }),
    );
    if (isCurrentSession?.call() == false) throw const _SessionChanged();
    await pendingMedia.markUploaded(media.id);
    final item = uploaded['item'];
    if (item is Map) {
      await _storeCanonicalCatalog(operation, Map<String, dynamic>.from(item));
    } else if (uploaded['url'] is String) {
      final latest = catalog.get(key);
      if (latest is Map && _revision(latest) == _revision(operation.payload)) {
        await catalog.put(key, {
          ...Map<String, dynamic>.from(latest),
          'cover_url': uploaded['url'],
          'cover_media_uuid': media.id,
          if (operation.resourceType == CatalogResourceType.crafts)
            'photo_path': uploaded['url'],
          'sync_status': 'synced',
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
    final key = privateCatalogKey(
      catalog,
      operation.ownerUserId,
      operation.resourceId,
    );
    final current = catalog.get(key);
    if (current is! Map) {
      return;
    }
    if (_revision(current) != _revision(operation.payload)) return;
    await catalog.put(key, {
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
    final key = privateCatalogKey(
      catalog,
      operation.ownerUserId,
      operation.resourceId,
    );
    final current = catalog.get(key);
    if (current is! Map) {
      return;
    }
    await catalog.put(key, {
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

  int _revision(Map<dynamic, dynamic> data) =>
      (data['local_revision'] as num? ?? 0).toInt();

  bool _different(Map<dynamic, dynamic> sent, Map<dynamic, dynamic> canonical) {
    const serverManaged = {
      'photo_path',
      'local_cover_path',
      'cover_url',
      'cover_media_uuid',
      'public_id',
      'server_id',
    };
    for (final key in canonical.keys) {
      if (serverManaged.contains(key)) continue;
      if (!sent.containsKey(key)) continue;
      final first = sent[key];
      final second = canonical[key];
      if (first == second) continue;
      final a = double.tryParse('$first');
      final b = double.tryParse('$second');
      if (a != null && b != null && a == b) continue;
      return true;
    }
    return false;
  }

  String _errorMessage(Object error) {
    if (error is RemoteUnauthorizedException) {
      return 'Sessão expirada. Entre novamente com a conta proprietária.';
    }
    if (error is RemoteApiException && error.statusCode == 422) {
      final errors = error.payload?['errors'];
      return 'Corrija o cadastro antes de sincronizar.${errors is Map ? ' ${errors.values.expand((value) => value is List ? value : [value]).join(' ')}' : ''}';
    }
    return error.toString();
  }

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

class _SessionChanged implements Exception {
  const _SessionChanged();
}
