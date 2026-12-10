import 'dart:typed_data';
import 'dart:async';

import '../local/local_database.dart';

class CatalogImageRepository {
  CatalogImageRepository(this.database, {required this.ownerUserId});

  final LocalDatabase database;
  final String ownerUserId;
  static const prefix = 'hive://catalog-images/';

  Future<String> save(
    String type,
    String itemId,
    String mediaId,
    Uint8List bytes,
  ) async {
    if (ownerUserId.isEmpty) throw StateError('Imagem exige proprietário.');
    final key = '$ownerUserId:$type:$itemId:$mediaId';
    await database.catalogImages.put(key, bytes);
    return '$prefix$key';
  }

  Future<Uint8List?> read(String path) async {
    if (ownerUserId.isEmpty) return null;
    if (path.startsWith('hive://craft-images/$ownerUserId:')) {
      return _bytes(database.craftImages.get(path.split('/').last));
    }
    if (!path.startsWith('$prefix$ownerUserId:')) return null;
    return _bytes(database.catalogImages.get(path.substring(prefix.length)));
  }

  static Uint8List? _bytes(Object? value) => switch (value) {
    Uint8List value => value,
    List value when value.every((item) => item is int) => Uint8List.fromList(
      value.cast<int>(),
    ),
    _ => null,
  };
}

class PublicExperienceImageRepository {
  PublicExperienceImageRepository(this.database, {this.byteBudget = maxBytes});
  final LocalDatabase database;
  final int byteBudget;
  Future<void> _writes = Future.value();
  static const maxBytes = 50 * 1024 * 1024;

  Stream<void> get changes =>
      database.publicExperienceImages.watch().map((_) {});

  String _key(String publicId, String revision) => '$publicId:$revision';

  Future<Uint8List?> read(String publicId, String? revision) async =>
      revision == null
      ? null
      : CatalogImageRepository._bytes(
          database.publicExperienceImages.get(_key(publicId, revision)),
        );

  Future<bool> save(String publicId, String revision, Uint8List bytes) async {
    final previousWrite = _writes;
    final gate = Completer<void>();
    _writes = gate.future;
    await previousWrite;
    try {
      return await _save(publicId, revision, bytes);
    } finally {
      gate.complete();
    }
  }

  Future<bool> _save(String publicId, String revision, Uint8List bytes) async {
    final key = _key(publicId, revision);
    final current = database.publicExperiences.get(publicId);
    if (current is Map && current['image_revision'] == revision) {
      for (final old in database.publicExperienceImages.keys.toList()) {
        if (old.toString().startsWith('$publicId:') && old != key) {
          await database.publicExperienceImages.delete(old);
        }
      }
    }
    final used = database.publicExperienceImages.values.fold<int>(
      0,
      (sum, value) => sum + (CatalogImageRepository._bytes(value)?.length ?? 0),
    );
    final previous =
        CatalogImageRepository._bytes(database.publicExperienceImages.get(key))
            ?.length ??
        0;
    if (bytes.length > 5 * 1024 * 1024 ||
        used - previous + bytes.length > byteBudget) {
      return false;
    }
    await database.publicExperienceImages.put(key, bytes);
    return true;
  }
}
