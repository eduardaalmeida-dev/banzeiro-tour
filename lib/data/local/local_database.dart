import 'package:hive_ce_flutter/hive_flutter.dart';

class LocalDatabase {
  LocalDatabase._({
    required this.schemaMeta,
    required this.boatTrips,
    required this.trails,
    required this.crafts,
    required this.meals,
    required this.craftImages,
    required this.profiles,
    required this.publicExperiences,
    required this.syncOutbox,
    required this.syncMeta,
    required this.pendingMedia,
    required this.legacyCatalogRecords,
    required this.catalogImages,
    required this.publicExperienceImages,
    required this.localities,
  });

  static const schemaVersion = 4;
  static const localitiesBox = 'localities';
  static const catalogImagesBox = 'catalog_images';
  static const publicExperienceImagesBox = 'public_experience_images';
  static const _schemaMetaBox = 'schema_meta';
  static const boatTripsBox = 'boat_trips';
  static const trailsBox = 'trails';
  static const craftsBox = 'crafts';
  static const mealsBox = 'meals';
  static const craftImagesBox = 'craft_images';
  static const profilesBox = 'profiles';
  static const publicExperiencesBox = 'public_experiences';
  static const syncOutboxBox = 'sync_outbox';
  static const syncMetaBox = 'sync_meta';
  static const pendingMediaBox = 'pending_media';
  static const legacyCatalogRecordsBox = 'legacy_catalog_records';
  static const _schemaVersionKey = 'schema_version';

  final Box<dynamic> schemaMeta;
  final Box<dynamic> boatTrips;
  final Box<dynamic> trails;
  final Box<dynamic> crafts;
  final Box<dynamic> meals;
  final Box<dynamic> craftImages;
  final Box<dynamic> profiles;
  final Box<dynamic> publicExperiences;
  final Box<dynamic> syncOutbox;
  final Box<dynamic> syncMeta;
  final Box<dynamic> pendingMedia;
  final Box<dynamic> legacyCatalogRecords;
  final Box<dynamic> catalogImages;
  final Box<dynamic> publicExperienceImages;
  final Box<dynamic> localities;

  static Future<LocalDatabase> initialize({String? storagePath}) async {
    if (storagePath == null) {
      await Hive.initFlutter();
    } else {
      Hive.init(storagePath);
    }

    final schemaMeta = await _openBox(_schemaMetaBox);
    final version = _readVersion(schemaMeta.get(_schemaVersionKey));
    await _migrate(schemaMeta, version);

    final database = LocalDatabase._(
      schemaMeta: schemaMeta,
      boatTrips: await _openBox(boatTripsBox),
      trails: await _openBox(trailsBox),
      crafts: await _openBox(craftsBox),
      meals: await _openBox(mealsBox),
      craftImages: await _openBox(craftImagesBox),
      profiles: await _openBox(profilesBox),
      publicExperiences: await _openBox(publicExperiencesBox),
      syncOutbox: await _openBox(syncOutboxBox),
      syncMeta: await _openBox(syncMetaBox),
      pendingMedia: await _openBox(pendingMediaBox),
      legacyCatalogRecords: await _openBox(legacyCatalogRecordsBox),
      catalogImages: await _openBox(catalogImagesBox),
      publicExperienceImages: await _openBox(publicExperienceImagesBox),
      localities: await _openBox(localitiesBox),
    );
    await database.recoverPendingWrites();
    return database;
  }

  static Future<void> _migrate(Box<dynamic> schemaMeta, int fromVersion) async {
    var current = fromVersion;

    if (current < 1) {
      await _openBox(boatTripsBox);
      await _openBox(trailsBox);
      await _openBox(craftsBox);
      await _openBox(mealsBox);
      await _openBox(craftImagesBox);
      current = 1;
      await schemaMeta.put(_schemaVersionKey, current);
    }

    if (current < 2) {
      final legacyRecords = await _openBox(legacyCatalogRecordsBox);
      for (final boxName in [boatTripsBox, trailsBox, craftsBox, mealsBox]) {
        final catalog = await _openBox(boxName);
        final records = catalog.toMap().entries.toList(growable: false);

        for (final entry in records) {
          if (entry.value is! Map) {
            continue;
          }
          final record = Map<dynamic, dynamic>.from(entry.value as Map);
          final owner = record['owner_user_id']?.toString().trim();
          if (owner != null && owner.isNotEmpty) {
            continue;
          }
          await legacyRecords.put('$boxName:${entry.key}', {
            ...record,
            'legacy_source_box': boxName,
            'legacy_key': '${entry.key}',
            'legacy_unowned': true,
          });
          await catalog.delete(entry.key);
        }
      }
      await _openBox(profilesBox);
      await _openBox(publicExperiencesBox);
      await _openBox(syncOutboxBox);
      await _openBox(syncMetaBox);
      await _openBox(pendingMediaBox);
      current = 2;
      await schemaMeta.put(_schemaVersionKey, current);
    }

    if (current < 3) {
      final images = await _openBox(catalogImagesBox);
      await _openBox(publicExperienceImagesBox);
      final oldImages = await _openBox(craftImagesBox);
      final crafts = await _openBox(craftsBox);
      for (final entry in crafts.toMap().entries) {
        if (entry.value is! Map) continue;
        final record = Map<dynamic, dynamic>.from(entry.value as Map);
        final owner = record['owner_user_id']?.toString();
        final path = record['photo_path']?.toString() ?? '';
        if (owner == null ||
            owner.isEmpty ||
            record['legacy_unowned'] == true ||
            !path.startsWith('hive://craft-images/$owner:') ||
            record['local_cover_path'] != null) {
          continue;
        }
        final bytes = oldImages.get(path.split('/').last);
        if (bytes == null) continue;
        final key = '$owner:crafts:${entry.key}:legacy';
        await images.put(key, bytes);
        await crafts.put(entry.key, {
          ...record,
          'local_cover_path': 'hive://catalog-images/$key',
        });
      }
      current = 3;
      await schemaMeta.put(_schemaVersionKey, current);
    }

    if (current < 4) {
      await _openBox(localitiesBox);
      current = 4;
      await schemaMeta.put(_schemaVersionKey, current);
    }

    if (current > schemaVersion) {
      throw StateError(
        'A base local requer uma versão mais recente do aplicativo.',
      );
    }
  }

  static Future<Box<dynamic>> _openBox(String name) => Hive.isBoxOpen(name)
      ? Future.value(Hive.box<dynamic>(name))
      : Hive.openBox<dynamic>(name);

  static int _readVersion(Object? value) => switch (value) {
    int value => value,
    num value => value.toInt(),
    String value => int.tryParse(value) ?? 0,
    _ => 0,
  };

  Future<void> close() => Hive.close();

  Box<dynamic> catalogBox(String name) => switch (name) {
    boatTripsBox => boatTrips,
    trailsBox => trails,
    craftsBox => crafts,
    mealsBox => meals,
    _ => throw StateError('Catálogo inválido.'),
  };

  Future<void> applyCatalogIntent(
    Map<dynamic, dynamic> intent, {
    Future<void> Function(String)? checkpoint,
  }) async {
    final image = intent['image'];
    if (image is Map) {
      await catalogImages.put(image['key'], image['bytes']);
      await checkpoint?.call('image');
    }
    final media = intent['media'];
    if (media is Map) {
      await pendingMedia.put(media['id'], media);
      await checkpoint?.call('media');
    }
    await catalogBox(intent['box'] as String)
        .put(intent['key'], intent['record']);
    await checkpoint?.call('catalog');
    for (final operation in (intent['operations'] as List).cast<Map>()) {
      await syncOutbox.put(operation['id'], operation);
    }
    for (final obsolete in intent['remove_operations'] as List) {
      await syncOutbox.delete(obsolete);
    }
    await checkpoint?.call('outbox');
    await Future.wait([
      catalogImages.flush(),
      pendingMedia.flush(),
      syncOutbox.flush(),
      catalogBox(intent['box'] as String).flush(),
    ]);
  }

  Future<void> recoverPendingWrites() async {
    for (final entry in syncMeta.toMap().entries) {
      if (entry.key.toString().startsWith('catalog_intent:') &&
          entry.value is Map) {
        await applyCatalogIntent(entry.value as Map);
        await syncMeta.delete(entry.key);
      }
    }
    for (final entry in syncOutbox.toMap().entries) {
      if (entry.value is Map && (entry.value as Map)['status'] == 'syncing') {
        await syncOutbox.put(entry.key, {
          ...Map<dynamic, dynamic>.from(entry.value as Map),
          'status': 'pending',
        });
      }
    }
  }
}
