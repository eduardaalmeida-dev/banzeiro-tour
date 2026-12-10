import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../domain/provider_catalog/locality.dart';
import '../local/local_database.dart';

class LocalityRepository extends ChangeNotifier {
  LocalityRepository({this.database, Future<String> Function()? loadBundled})
    : _loadBundled =
          loadBundled ??
          (() =>
              rootBundle.loadString('assets/data/tourist_localities.v1.json'));
  static final bundled = LocalityRepository();
  final LocalDatabase? database;
  final Future<String> Function() _loadBundled;
  LocalitySnapshot? _snapshot;
  Future<void>? _initializing;
  Future<void> _updates = Future.value();
  final Map<String, String> _preferences = {};

  int get version => _snapshot?.version ?? 0;
  List<Locality> get items => _snapshot?.items ?? const [];
  Locality? find(String? id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<void> initialize() {
    if (_snapshot != null) return Future.value();
    return _initializing ??= _initialize().whenComplete(
      () => _initializing = null,
    );
  }

  Future<void> _initialize() async {
    final stored = database?.localities.get('snapshot');
    if (stored is Map) {
      try {
        _snapshot = LocalitySnapshot.fromMap(stored);
      } on FormatException {
        /* Recover from the bundled reference. */
      }
    }
    if (_snapshot == null) {
      await acceptSnapshot(jsonDecode(await _loadBundled()) as Map);
    }
  }

  Future<bool> acceptSnapshot(Map<dynamic, dynamic> raw) {
    final next = _updates.then((_) => _acceptSnapshot(raw));
    _updates = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  Future<bool> _acceptSnapshot(Map<dynamic, dynamic> raw) async {
    final next = LocalitySnapshot.fromMap(raw);
    final current = _snapshot;
    if (current != null && next.version <= current.version) return false;
    if (current != null &&
        current.items.any(
          (old) => !next.items.any((item) => item.id == old.id),
        )) {
      throw const FormatException(
        'A atualização deve preservar as localidades históricas.',
      );
    }
    await database?.localities.put('snapshot', next.raw);
    await database?.localities.flush();
    _snapshot = next;
    notifyListeners();
    return true;
  }

  Future<void> refresh(Future<Map<String, dynamic>> Function() fetch) async {
    await initialize();
    await acceptSnapshot(await fetch());
  }

  String _key(String owner) => 'tourist:$owner:selected_locality_id';
  Future<String?> selection(String owner) async {
    await initialize();
    final key = _key(owner);
    final stored = database?.syncMeta.get(key) ?? _preferences[key];
    if (stored is String && find(stored)?.active == true) return stored;
    if (stored != null) await select(owner, null);
    return null;
  }

  Future<void> select(String owner, String? id) async {
    if (id != null && find(id)?.active != true) {
      throw StateError('Escolha uma localidade ativa.');
    }
    final key = _key(owner);
    if (id == null) {
      await database?.syncMeta.delete(key);
      _preferences.remove(key);
    } else {
      await database?.syncMeta.put(key, id);
      _preferences[key] = id;
    }
  }
}
