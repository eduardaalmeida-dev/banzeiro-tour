import 'dart:io';
import 'dart:typed_data';

import 'package:banzeiro_tour/data/local/local_database.dart';
import 'package:banzeiro_tour/data/repositories/catalog_image_repositories.dart';
import 'package:banzeiro_tour/data/repositories/offline_sync_repositories.dart';
import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final stage in ['image', 'media', 'catalog', 'outbox']) {
    test(
      'interruption at $stage recovers one offer and its image and queue',
      () async {
        final directory = await Directory.systemTemp.createTemp(
          'banzeiro-intent-',
        );
        LocalDatabase? database;
        try {
          database = await LocalDatabase.initialize(
            storagePath: directory.path,
          );
          final catalog = OfflineCatalogRepository(
            database,
            ownerUserId: 'owner',
            checkpoint: (step) async {
              if (step == stage) throw StateError('Interrupção simulada');
            },
          );
          await expectLater(
            catalog.saveOffer(CatalogResourceType.trails, 'item', {
              'id': 'item',
              'name': 'Samaúma',
              'price': 87.5,
            }, imageBytes: Uint8List.fromList([1, 2, 3])),
            throwsStateError,
          );
          final intent = database.syncMeta.values.whereType<Map>().single;
          final operationIds = (intent['operations'] as List)
              .map((raw) => (raw as Map)['id'])
              .toSet();
          await database.close();
          database = await LocalDatabase.initialize(
            storagePath: directory.path,
          );
          expect(database.trails.length, 1);
          final stored = database.trails.get('item') as Map;
          expect(stored['owner_user_id'], 'owner');
          expect(stored['price'], 87.5);
          expect(
            await CatalogImageRepository(
              database,
              ownerUserId: 'owner',
            ).read(stored['local_cover_path'] as String),
            [1, 2, 3],
          );
          expect(database.syncOutbox.keys.toSet(), operationIds);
          expect(database.pendingMedia.length, 1);
          expect(
            database.syncMeta.keys.where(
              (key) => key.toString().startsWith('catalog_intent:'),
            ),
            isEmpty,
          );
          await database.close();
          database = await LocalDatabase.initialize(
            storagePath: directory.path,
          );
          expect(database.syncOutbox.length, 2);
        } finally {
          await database?.close();
          await directory.delete(recursive: true);
        }
      },
    );
  }

  test(
    'same private UUID in different accounts does not overwrite private work',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'banzeiro-scoped-uuid-',
      );
      LocalDatabase? database;
      try {
        database = await LocalDatabase.initialize(storagePath: directory.path);
        await OfflineCatalogRepository(
          database,
          ownerUserId: 'first',
        ).saveOffer(CatalogResourceType.trails, 'shared', {
          'id': 'shared',
          'name': 'Primeira',
        });
        await OfflineCatalogRepository(
          database,
          ownerUserId: 'second',
        ).saveOffer(CatalogResourceType.trails, 'shared', {
          'id': 'shared',
          'name': 'Segunda',
        });
        expect(database.trails.length, 2);
        expect(
          (database.trails.get('shared') as Map)['owner_user_id'],
          'first',
        );
        expect(
          (database.trails.get('second:shared') as Map)['owner_user_id'],
          'second',
        );
        expect(
          (await HiveSyncOutboxRepository(
            database,
          ).listReady('first', DateTime.utc(2030))).length,
          1,
        );
        expect(
          (await HiveSyncOutboxRepository(
            database,
          ).listReady('second', DateTime.utc(2030))).length,
          1,
        );
      } finally {
        await database?.close();
        await directory.delete(recursive: true);
      }
    },
  );
}
