import 'dart:io';
import 'dart:typed_data';

import 'package:banzeiro_tour/data/local/local_database.dart';
import 'package:banzeiro_tour/data/repositories/catalog_image_repositories.dart';
import 'package:banzeiro_tour/data/repositories/offline_sync_repositories.dart';
import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'v3 migrates owned craft bytes idempotently without changing pending work',
    () async {
      final directory = await Directory.systemTemp.createTemp('banzeiro-v3-');
      LocalDatabase? database;
      try {
        database = await LocalDatabase.initialize(storagePath: directory.path);
        await database.schemaMeta.put('schema_version', 2);
        await database.craftImages.put(
          'owner:item',
          Uint8List.fromList([1, 2, 3]),
        );
        await database.crafts.put('item', {
          'id': 'item',
          'owner_user_id': 'owner',
          'photo_path': 'hive://craft-images/owner:item',
          'quantity': 7,
          'version': 4,
        });
        await database.syncOutbox.put('operation', {
          'owner_user_id': 'owner',
          'payload': {'name': 'Pendente'},
        });
        await database.close();
        database = await LocalDatabase.initialize(storagePath: directory.path);
        final path =
            (database.crafts.get('item') as Map)['local_cover_path'] as String;
        expect(
          await CatalogImageRepository(
            database,
            ownerUserId: 'owner',
          ).read(path),
          [1, 2, 3],
        );
        expect(
          await CatalogImageRepository(
            database,
            ownerUserId: 'other',
          ).read(path),
          isNull,
        );
        expect((database.crafts.get('item') as Map)['version'], 4);
        expect((database.crafts.get('item') as Map)['quantity'], 7);
        expect(database.syncOutbox.get('operation'), {
          'owner_user_id': 'owner',
          'payload': {'name': 'Pendente'},
        });
        await database.schemaMeta.put('schema_version', 2);
        await database.close();
        database = await LocalDatabase.initialize(storagePath: directory.path);
        expect(database.catalogImages.length, 1);
        expect(database.schemaMeta.get('schema_version'), 4);
        expect(database.craftImages.get('owner:item'), [1, 2, 3]);
      } finally {
        await database?.close();
        await directory.delete(recursive: true);
      }
    },
  );

  test('public cache reconciles legacy IDs but never overwrites another canonical offer', () async {
    final directory = await Directory.systemTemp.createTemp(
      'banzeiro-public-ids-',
    );
    LocalDatabase? database;
    try {
      database = await LocalDatabase.initialize(storagePath: directory.path);
      await database.publicExperiences.put('trails:private', {
        'id': 'trails:private',
        'title': 'Conteúdo antigo',
      });
      final repository = HivePublicExperienceRepository(database);
      await repository.savePage([
        PublicExperience(
          id: 'trails:first',
          legacyId: 'trails:private',
          category: 'trails',
          title: 'Primeira',
          providerName: 'Primeiro guia',
          updatedAt: DateTime.utc(2026, 12, 9),
        ),
        PublicExperience(
          id: 'trails:second',
          legacyId: 'trails:private',
          category: 'trails',
          title: 'Segunda',
          providerName: 'Segundo guia',
        ),
      ]);
      await repository.savePage([
        PublicExperience(
          id: 'trails:first',
          category: 'trails',
          title: 'Resposta atrasada',
          providerName: 'Guia',
          updatedAt: DateTime.utc(2026, 12, 1),
        ),
      ]);
      expect(database.publicExperiences.get('trails:private'), isNull);
      expect((await repository.list()).length, 2);
      expect((await repository.findById('trails:first'))?.title, 'Primeira');
      expect((await repository.findById('trails:second'))?.title, 'Segunda');
      expect((await repository.findById('trails:first'))?.cachedAt, isNotNull);
      await database.close();
      database = await LocalDatabase.initialize(storagePath: directory.path);
      expect((await HivePublicExperienceRepository(database).list()).length, 2);
    } finally {
      await database?.close();
      await directory.delete(recursive: true);
    }
  });
}
