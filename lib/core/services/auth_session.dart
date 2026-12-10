import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class KeyValueStorage {
  Future<void> delete(String key);

  Future<String?> read(String key);

  Future<void> write({required String key, required String value});
}

class SecureKeyValueStorage implements KeyValueStorage {
  SecureKeyValueStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<void> delete(String key) => _storage.delete(key: key);

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write({required String key, required String value}) {
    return _storage.write(key: key, value: value);
  }
}

class AuthSession {
  AuthSession({KeyValueStorage? storage})
    : _storage = storage ?? SecureKeyValueStorage();

  static const _tokenKey = 'banzeiro_auth_token';
  static const _logoutKey = 'banzeiro_signed_out';
  static Future<void>? _transitionLock;
  bool _blocked = false;

  final KeyValueStorage _storage;

  Future<void> clearToken() => _storage.delete(_tokenKey);

  Future<String?> readToken() async {
    if (_blocked || await _storage.read(_logoutKey) != null) return null;
    final token = await _storage.read(_tokenKey);
    return _blocked ? null : token;
  }

  void blockPrivateAccess() => _blocked = true;
  Future<String?> captureTokenForLogout() => _storage.read(_tokenKey);
  void allowPrivateAccess() => _blocked = false;

  Future<void> finishLogout() async {
    _blocked = true;
    await _storage.write(key: _logoutKey, value: '1');
    await clearToken();
    if (await _storage.read(_tokenKey) != null) {
      throw StateError('Não foi possível remover a sessão. Tente novamente.');
    }
  }

  static Future<T> transition<T>(Future<T> Function() action) async {
    while (_transitionLock != null) {
      await _transitionLock;
    }
    final lock = Completer<void>();
    _transitionLock = lock.future;
    try {
      return await action();
    } finally {
      _transitionLock = null;
      lock.complete();
    }
  }

  Future<void> saveToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.delete(_logoutKey);
    _blocked = false;
  }
}
