import 'package:dio/dio.dart';

class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.code = 'UNKNOWN_ERROR',
  });

  final int? statusCode;
  final String code;
  final String message;

  factory ApiException.fromDioException(DioException err) {
    final Response<dynamic>? res = err.response;
    final dynamic body = res?.data;
    if (body is Map<String, dynamic>) {
      final dynamic error = body['error'];
      if (error is Map<String, dynamic>) {
        final String code = (error['code'] as String?) ?? 'API_ERROR';
        String msg = (error['message'] as String?) ?? 'Request failed';
        final dynamic details = error['details'];
        if (details is List && details.isNotEmpty) {
          final dynamic first = details.first;
          if (first is Map && first['message'] is String) {
            msg = first['message'] as String;
          }
        }
        return ApiException(
          statusCode: res?.statusCode,
          code: code,
          message: msg,
        );
      }
      if (body['message'] is String) {
        return ApiException(
          statusCode: res?.statusCode,
          message: body['message'] as String,
        );
      }
    }

    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiException(
          code: 'TIMEOUT',
          message: 'Connection timed out. Please check your internet.',
        );
      case DioExceptionType.connectionError:
        return const ApiException(
          code: 'NETWORK_ERROR',
          message: 'Cannot reach the server. Make sure the backend is running.',
        );
      default:
        final String fallbackMsg = err.message ??
            (err.error != null ? err.error.toString() : 'Unexpected network error');
        return ApiException(
          statusCode: res?.statusCode,
          code: 'REQUEST_FAILED',
          message: fallbackMsg,
        );
    }
  }

  @override
  String toString() => message;
}
