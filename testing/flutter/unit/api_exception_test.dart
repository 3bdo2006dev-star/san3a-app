// Unit tests for lib/core/network/api_exception.dart
// Run: flutter test testing/flutter/unit/api_exception_test.dart
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:san3a/core/network/api_exception.dart';

DioException _withResponse(int statusCode, dynamic body) {
  final RequestOptions opts = RequestOptions(path: '/test');
  return DioException(
    requestOptions: opts,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(
      requestOptions: opts,
      statusCode: statusCode,
      data: body,
    ),
  );
}

void main() {
  group('ApiException.fromDioException', () {
    test('maps the backend error envelope (code + message)', () {
      final ApiException e = ApiException.fromDioException(
        _withResponse(422, <String, dynamic>{
          'error': <String, dynamic>{
            'code': 'VALIDATION_ERROR',
            'message': 'Invalid phone number',
          },
        }),
      );
      expect(e.statusCode, 422);
      expect(e.code, 'VALIDATION_ERROR');
      expect(e.message, 'Invalid phone number');
      expect(e.toString(), 'Invalid phone number');
    });

    test('prefers the first validation detail message when present', () {
      final ApiException e = ApiException.fromDioException(
        _withResponse(422, <String, dynamic>{
          'error': <String, dynamic>{
            'code': 'VALIDATION_ERROR',
            'message': 'Payload invalid',
            'details': <dynamic>[
              <String, dynamic>{'field': 'phone', 'message': 'Phone must be 11 digits'},
            ],
          },
        }),
      );
      expect(e.message, 'Phone must be 11 digits');
    });

    test('falls back to a top-level message field', () {
      final ApiException e = ApiException.fromDioException(
        _withResponse(500, <String, dynamic>{'message': 'Server exploded'}),
      );
      expect(e.message, 'Server exploded');
      expect(e.statusCode, 500);
    });

    test('maps timeouts to TIMEOUT', () {
      final ApiException e = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/slow'),
          type: DioExceptionType.connectionTimeout,
        ),
      );
      expect(e.code, 'TIMEOUT');
    });

    test('maps connection errors to NETWORK_ERROR', () {
      final ApiException e = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/down'),
          type: DioExceptionType.connectionError,
        ),
      );
      expect(e.code, 'NETWORK_ERROR');
      expect(e.message, contains('Cannot reach the server'));
    });

    test('maps other failures to REQUEST_FAILED', () {
      final ApiException e = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/x'),
          type: DioExceptionType.badCertificate,
          message: 'bad cert',
        ),
      );
      expect(e.code, 'REQUEST_FAILED');
    });
  });
}
