import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../data/models/app_user.dart';

class TokenStorage {
  TokenStorage._();

  static final TokenStorage instance = TokenStorage._();

  static const String _kAccess = 'access_token';
  static const String _kRefresh = 'refresh_token';
  static const String _kLocale = 'app_locale';
  static const String _kUser = 'auth_user_json';

  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final Map<String, String> _memoryFallback = <String, String>{};

  Future<void> _safeWrite(String key, String value) async {
    _memoryFallback[key] = value;
    try {
      await _storage.write(key: key, value: value);
    } catch (e) {
      debugPrint('TokenStorage._safeWrite($key) error: $e');
    }
  }

  Future<String?> _safeRead(String key) async {
    try {
      final String? val = await _storage.read(key: key);
      if (val != null) {
        _memoryFallback[key] = val;
      }
      return val;
    } catch (e) {
      debugPrint('TokenStorage._safeRead($key) error: $e');
      // Self-heal corrupted WebCrypto / secure-storage entries (e.g. OperationError on Web).
      try {
        await _storage.delete(key: key);
      } catch (_) {}
      return _memoryFallback[key];
    }
  }

  Future<void> _safeDelete(String key) async {
    _memoryFallback.remove(key);
    try {
      await _storage.delete(key: key);
    } catch (e) {
      debugPrint('TokenStorage._safeDelete($key) error: $e');
    }
  }

  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required AppUser user,
  }) async {
    await Future.wait<void>(<Future<void>>[
      _safeWrite(_kAccess, accessToken),
      _safeWrite(_kRefresh, refreshToken),
      _safeWrite(_kUser, jsonEncode(user.toJson())),
    ]);
  }

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await Future.wait<void>(<Future<void>>[
      _safeWrite(_kAccess, accessToken),
      _safeWrite(_kRefresh, refreshToken),
    ]);
  }

  Future<void> saveUser(AppUser user) =>
      _safeWrite(_kUser, jsonEncode(user.toJson()));

  Future<String?> getAccessToken() => _safeRead(_kAccess);

  Future<String?> getRefreshToken() => _safeRead(_kRefresh);

  Future<AppUser?> getSavedUser() async {
    final String? raw = await _safeRead(_kUser);
    if (raw == null || raw.isEmpty) return null;
    try {
      final dynamic decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AppUser.fromJson(decoded);
      }
    } catch (_) {
      // Ignore corrupted local cache.
    }
    return null;
  }

  Future<bool> hasSavedLocale() async =>
      (await _safeRead(_kLocale)) != null;

  Future<String> getLocaleCode() async =>
      await _safeRead(_kLocale) ?? 'en';

  Future<void> saveLocaleCode(String code) =>
      _safeWrite(_kLocale, code);

  Future<void> clearSession() async {
    await Future.wait<void>(<Future<void>>[
      _safeDelete(_kAccess),
      _safeDelete(_kRefresh),
      _safeDelete(_kUser),
    ]);
  }
}
