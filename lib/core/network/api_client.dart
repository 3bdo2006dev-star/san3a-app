import 'package:dio/dio.dart';

import 'api_config.dart';
import 'api_exception.dart';
import 'token_storage.dart';

class ApiClient {
  ApiClient._() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        headers: const <String, dynamic>{
          'Accept': 'application/json',
        },
      ),
    );
    _refreshDio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        headers: const <String, dynamic>{
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (RequestOptions options, RequestInterceptorHandler handler) async {
          final String? token = await _storage.getAccessToken();
          final String lang = await _storage.getLocaleCode();
          options.headers['Accept-Language'] = lang;
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (DioException err, ErrorInterceptorHandler handler) async {
          final int? status = err.response?.statusCode;
          final String path = err.requestOptions.path;
          final bool isAuthPublic = path.startsWith('/auth/login') ||
              path.startsWith('/auth/register') ||
              path.startsWith('/auth/refresh') ||
              path.startsWith('/auth/otp/') ||
              path.startsWith('/auth/password/');

          final bool alreadyRetried = err.requestOptions.extra['_retried'] == true;
          if (status == 401 && !isAuthPublic && !alreadyRetried) {
            final String? newAccessToken = await _refreshAccessToken();
            if (newAccessToken != null && newAccessToken.isNotEmpty) {
              final RequestOptions retryOpts = err.requestOptions;
              retryOpts.extra['_retried'] = true;
              retryOpts.headers['Authorization'] = 'Bearer $newAccessToken';
              try {
                final Response<dynamic> retryResponse = await _dio.fetch<dynamic>(retryOpts);
                return handler.resolve(retryResponse);
              } on DioException catch (retryErr) {
                return handler.next(retryErr);
              }
            }
          }
          handler.next(err);
        },
      ),
    );
  }

  static final ApiClient instance = ApiClient._();

  final TokenStorage _storage = TokenStorage.instance;
  late final Dio _dio;
  late final Dio _refreshDio;
  Future<String?>? _refreshInFlight;

  Future<String?> _refreshAccessToken() {
    if (_refreshInFlight != null) return _refreshInFlight!;
    _refreshInFlight = _performRefresh().whenComplete(() {
      _refreshInFlight = null;
    });
    return _refreshInFlight!;
  }

  Future<String?> _performRefresh() async {
    final String? refreshToken = await _storage.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) return null;
    try {
      final Response<dynamic> res = await _refreshDio.post<dynamic>(
        '/auth/refresh',
        data: <String, dynamic>{'refresh_token': refreshToken},
      );
      final Map<String, dynamic> data = extractMap(res);
      final String? newAccess = data['access_token'] as String?;
      final String? newRefresh = data['refresh_token'] as String?;
      if (newAccess != null && newRefresh != null) {
        await _storage.saveTokens(
          accessToken: newAccess,
          refreshToken: newRefresh,
        );
        return newAccess;
      }
    } catch (_) {
      await _storage.clearSession();
    }
    return null;
  }

  Future<Response<dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      return await _dio.get<dynamic>(path, queryParameters: queryParameters);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Response<dynamic>> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? headers,
  }) async {
    try {
      return await _dio.post<dynamic>(
        path,
        data: data,
        options: headers != null ? Options(headers: headers) : null,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Response<dynamic>> patch(
    String path, {
    dynamic data,
  }) async {
    try {
      return await _dio.patch<dynamic>(path, data: data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Response<dynamic>> put(
    String path, {
    dynamic data,
  }) async {
    try {
      return await _dio.put<dynamic>(path, data: data);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Response<dynamic>> delete(String path) async {
    try {
      return await _dio.delete<dynamic>(path);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<Response<dynamic>> postMultipart(
    String path,
    FormData formData,
  ) async {
    try {
      return await _dio.post<dynamic>(
        path,
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  static dynamic extractData(Response<dynamic> response) {
    final dynamic body = response.data;
    if (body is Map<String, dynamic>) {
      return body['data'];
    }
    return body;
  }

  static Map<String, dynamic> extractMap(Response<dynamic> response) {
    final dynamic data = extractData(response);
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  static List<Map<String, dynamic>> extractList(Response<dynamic> response) {
    final dynamic data = extractData(response);
    if (data is List) {
      return data
          .whereType<Map<dynamic, dynamic>>()
          .map((Map<dynamic, dynamic> e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return <Map<String, dynamic>>[];
  }
}
