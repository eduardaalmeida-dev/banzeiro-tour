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
  });

  static const schemaVersion = 2;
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

  static Future<LocalDatabase> initialize({String? storagePath}) async {
    if (storagePath == null) {
      await Hive.initFlutter();
    } else {
      Hive.init(storagePath);
    }

    final schemaMeta = await _openBox(_schemaMetaBox);
    final version = _readVersion(schemaMeta.get(_schemaVersionKey));
    await _migrate(schemaMeta, version);

    return LocalDatabase._(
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
    );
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
}
