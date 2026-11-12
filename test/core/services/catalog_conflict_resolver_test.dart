import 'dart:io';

import 'package:banzeiro_tour/core/services/catalog_conflict_resolver.dart';
import 'package:banzeiro_tour/data/local/local_database.dart';
import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'discard and keep-draft choices never silently overwrite a local conflict',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'banzeiro-conflict-resolver-test-',
      );
      try {
        final database = await LocalDatabase.initialize(
          storagePath: directory.path,
        );
        await _writeConflict(database, 'trip-discard');
        final resolver = CatalogConflictResolver(database);

        await resolver.discardLocalChange(
          CatalogResourceType.boatTrips,
          'trip-discard',
        );

        final discarded = database.boatTrips.get('trip-discard') as Map;
        expect(discarded['boat_name'], 'Versão remota');
        expect(discarded['sync_status'], 'synced');
        expect(database.syncOutbox.values, isEmpty);

        await _writeConflict(database, 'trip-draft');
        await resolver.keepLocalDraft(
          CatalogResourceType.boatTrips,
          'trip-draft',
        );

        final draft = database.boatTrips.get('trip-draft') as Map;
        expect(draft['boat_name'], 'Minha edição local');
        expect(draft['sync_status'], 'draft');
        expect(draft['publication_state'], 'draft');
        expect(draft['sync_conflict_remote'], isA<Map>());
        expect(database.syncOutbox.values, isEmpty);
        await database.close();
      } finally {
        if (await directory.exists()) {
          await directory.delete(recursive: true);
        }
      }
    },
  );
}

Future<void> _writeConflict(LocalDatabase database, String id) async {
  await database.boatTrips.put(id, {
    'id': id,
    'owner_user_id': 'provider-1',
    'boat_name': 'Minha edição local',
    'sync_status': 'conflict',
    'sync_conflict_local': {
      'id': id,
      'boat_name': 'Minha edição local',
      'owner_user_id': 'provider-1',
      'version': 1,
    },
    'sync_conflict_remote': {
      'id': 99,
      'client_uuid': id,
      'version': 2,
      'publication_state': 'published',
      'data': {'boat_name': 'Versão remota'},
    },
  });
  await database.syncOutbox.put('conflict-$id', {
    'id': 'conflict-$id',
    'owner_user_id': 'provider-1',
    'resource_type': 'boat_trips',
    'resource_id': id,
    'kind': 'upsertCatalog',
    'payload': {'id': id},
    'created_at': DateTime.utc(2026, 10, 27).toIso8601String(),
    'status': 'conflict',
    'attempt_count': 0,
  });
}
