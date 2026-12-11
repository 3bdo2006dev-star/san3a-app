import 'dart:convert';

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

  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required AppUser user,
  }) async {
    await Future.wait<void>(<Future<void>>[
      _storage.write(key: _kAccess, value: accessToken),
      _storage.write(key: _kRefresh, value: refreshToken),
      _storage.write(key: _kUser, value: jsonEncode(user.toJson())),
    ]);
  }

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await Future.wait<void>(<Future<void>>[
      _storage.write(key: _kAccess, value: accessToken),
      _storage.write(key: _kRefresh, value: refreshToken),
    ]);
  }

  Future<void> saveUser(AppUser user) =>
      _storage.write(key: _kUser, value: jsonEncode(user.toJson()));

  Future<String?> getAccessToken() => _storage.read(key: _kAccess);

  Future<String?> getRefreshToken() => _storage.read(key: _kRefresh);

  Future<AppUser?> getSavedUser() async {
    final String? raw = await _storage.read(key: _kUser);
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

  Future<String> getLocaleCode() async =>
      await _storage.read(key: _kLocale) ?? 'en';

  Future<void> saveLocaleCode(String code) =>
      _storage.write(key: _kLocale, value: code);

  Future<void> clearSession() async {
    await Future.wait<void>(<Future<void>>[
      _storage.delete(key: _kAccess),
      _storage.delete(key: _kRefresh),
      _storage.delete(key: _kUser),
    ]);
  }
}
