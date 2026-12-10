import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:banzeiro_tour/data/local/local_database.dart';
import 'package:banzeiro_tour/data/repositories/locality_repository.dart';
import 'package:banzeiro_tour/domain/provider_catalog/models.dart';
import 'package:banzeiro_tour/domain/offline_sync/offline_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<String> manifest() =>
      File('assets/data/tourist_localities.v1.json').readAsString();

  test('bundled reference supports search and account preferences before any network access', () async {
    final repository = LocalityRepository(loadBundled: manifest);
    await repository.initialize();
    expect(repository.items, hasLength(39));
    expect(
      repository.items.where((item) => item.matches('sao joao')).single.id,
      'am-manaus-sao-joao-do-tupe',
    );
    expect(
      repository.find('am-iranduba-tumbira')!.municipalityId,
      'am-iranduba',
    );
    await repository.select('one', 'am-iranduba-tumbira');
    expect(await repository.selection('one'), 'am-iranduba-tumbira');
    expect(await repository.selection('two'), isNull);
    expect(await repository.selection('public'), isNull);
    await expectLater(repository.select('one', 'unknown'), throwsStateError);
    repository.dispose();
  });

  test('schema four reopens locality snapshot and keeps pending private work untouched', () async {
    final directory = await Directory.systemTemp.createTemp(
      'banzeiro-localities-',
    );
    try {
      var database = await LocalDatabase.initialize(
        storagePath: directory.path,
      );
      await database.schemaMeta.put('schema_version', 3);
      await database.syncOutbox.put('pending', {
        'owner_user_id': 'owner',
        'marker': 'preserve',
      });
      await database.catalogImages.put('private', [1, 2, 3]);
      await database.close();
      database = await LocalDatabase.initialize(storagePath: directory.path);
      final repository = LocalityRepository(
        database: database,
        loadBundled: manifest,
      );
      await repository.initialize();
      await repository.select('one', 'am-iranduba');
      repository.dispose();
      await database.close();
      database = await LocalDatabase.initialize(storagePath: directory.path);
      final reopened = LocalityRepository(
        database: database,
        loadBundled: () async =>
            throw StateError('Must use persisted snapshot'),
      );
      await reopened.initialize();
      expect(reopened.items, hasLength(39));
      expect(await reopened.selection('one'), 'am-iranduba');
      expect(database.schemaMeta.get('schema_version'), 4);
      expect(database.syncOutbox.get('pending')['marker'], 'preserve');
      expect(database.catalogImages.get('private'), [1, 2, 3]);
      reopened.dispose();
      await database.close();
    } finally {
      if (await directory.exists()) await directory.delete(recursive: true);
    }
  });

  test('only complete valid newer snapshots replace reference and inactivation clears preference', () async {
    final repository = LocalityRepository(loadBundled: manifest);
    await repository.initialize();
    await repository.select('one', 'am-iranduba-tumbira');
    final next = jsonDecode(await manifest()) as Map<String, dynamic>;
    next['version'] = 2;
    (next['data'] as List).firstWhere(
      (row) => row['id'] == 'am-iranduba-tumbira',
    )['active'] = false;
    expect(await repository.acceptSnapshot(next), isTrue);
    expect(await repository.selection('one'), isNull);
    expect(
      await repository.acceptSnapshot(jsonDecode(await manifest()) as Map),
      isFalse,
    );
    final invalid = jsonDecode(await manifest()) as Map<String, dynamic>;
    invalid['version'] = 3;
    (invalid['data'] as List).last['parent_id'] = 'unknown';
    await expectLater(
      repository.acceptSnapshot(invalid),
      throwsFormatException,
    );
    await expectLater(
      repository.refresh(() async => throw const SocketException('offline')),
      throwsA(isA<SocketException>()),
    );
    expect(repository.version, 2);
    expect(repository.items, hasLength(39));
    repository.dispose();
  });

  test('offer and public geography survive serialization without changing legacy interpretation', () {
    final offer = OfferPresentation.fromMap({
      'locality_id': 'am-iranduba-tumbira',
      'location_version': 1,
      'community': 'Tumbira — Iranduba, AM',
    });
    expect(
      offer.copyWith(coverUrl: 'cover').toMap()['locality_id'],
      'am-iranduba-tumbira',
    );
    expect(
      OfferPresentation.fromMap({'community': 'Texto antigo'}).localityId,
      isNull,
    );
    final experience = PublicExperience.fromMap({
      'id': 'trails:one',
      'title': 'Trilha',
      'category': 'trails',
      'provider_name': 'Guia',
      'locality_id': 'am-iranduba-tumbira',
      'municipality_id': 'am-iranduba',
      'projection_schema_version': 2,
      'description': 'Real',
    });
    final restored = PublicExperience.fromMap(experience.toMap());
    expect(restored.matchesLocality('am-iranduba'), isTrue);
    expect(restored.matchesLocality('am-manaus'), isFalse);
    expect(restored.description, 'Real');
    expect(
      PublicExperience.fromMap({'community': 'Tumbira'})
          .matchesLocality('am-iranduba-tumbira'),
      isFalse,
    );
  });
}
