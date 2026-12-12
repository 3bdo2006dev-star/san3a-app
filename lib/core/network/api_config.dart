import 'package:flutter/foundation.dart';

/// Backend connection settings.
/// Override at build/run time with:
/// `flutter run --dart-define=API_BASE_URL=http://192.168.1.10:3000/api/v1`
abstract final class ApiConfig {
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _prodBaseUrl = 'https://san3a-app-xi.vercel.app/api/v1';

  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl.endsWith('/')
          ? _envBaseUrl.substring(0, _envBaseUrl.length - 1)
          : _envBaseUrl;
    }
    if (kReleaseMode) {
      return _prodBaseUrl;
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000/api/v1';
    }
    return 'http://localhost:3000/api/v1';
  }

  static String get socketUrl {
    final String api = baseUrl;
    if (api.endsWith('/api/v1')) {
      return api.substring(0, api.length - '/api/v1'.length);
    }
    return api;
  }

  static String resolveMediaUrl(String? pathOrUrl) {
    if (pathOrUrl == null || pathOrUrl.isEmpty) return '';
    if (pathOrUrl.startsWith('http://') || pathOrUrl.startsWith('https://')) {
      return pathOrUrl;
    }
    final String host = socketUrl;
    if (pathOrUrl.startsWith('/')) return '$host$pathOrUrl';
    return '$host/$pathOrUrl';
  }
}
