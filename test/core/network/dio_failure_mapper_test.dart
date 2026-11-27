import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/core/errors/request_failure.dart';
import 'package:soundify/core/network/dio_failure_mapper.dart';

void main() {
  const retryAfterDate = 'Fri, 27 Nov 2026 12:10:00 GMT';
  const bodyWithRetryDelay = {
    'error': {
      'code': 'rate_limited',
      'message': 'Try again later',
      'details': {'retry_after': 60},
    },
  };

  test('maps server error fields and prefers numeric Retry-After', () {
    final exception = _responseException(
      retryAfter: '45',
      body: bodyWithRetryDelay,
    );

    final failure = mapDioFailure(exception);

    expect(failure.kind, RequestFailureKind.response);
    expect(failure.statusCode, 429);
    expect(failure.code, 'rate_limited');
    expect(failure.message, 'Try again later');
    expect(failure.retryAfter, const Duration(seconds: 45));
  });

  for (final retryAfter in [
    null,
    '-1',
    'invalid',
    '0xff',
    '9223372036854775807',
    retryAfterDate,
  ]) {
    test('uses the body retry delay when Retry-After is $retryAfter', () {
      final exception = _responseException(
        retryAfter: retryAfter,
        body: bodyWithRetryDelay,
      );

      final failure = mapDioFailure(exception);

      expect(failure.retryAfter, const Duration(seconds: 60));
    });
  }

  test('keeps metadata for a non-JSON body and ignores date-based delays', () {
    final exception = _responseException(
      retryAfter: retryAfterDate,
      body: 'Rate limited',
    );

    final failure = mapDioFailure(exception);

    expect(failure.statusCode, 429);
    expect(failure.code, isNull);
    expect(failure.message, isNull);
    expect(failure.retryAfter, isNull);
  });

  const failureKinds = {
    DioExceptionType.receiveTimeout: RequestFailureKind.timeout,
    DioExceptionType.connectionError: RequestFailureKind.connection,
    DioExceptionType.cancel: RequestFailureKind.cancelled,
    DioExceptionType.unknown: RequestFailureKind.unexpected,
  };

  for (final entry in failureKinds.entries) {
    test('maps ${entry.key.name} without requiring a response', () {
      final exception = DioException(
        requestOptions: RequestOptions(path: '/users/me'),
        type: entry.key,
      );

      final failure = mapDioFailure(exception);

      expect(failure.kind, entry.value);
      expect(failure.statusCode, isNull);
    });
  }
}

DioException _responseException({String? retryAfter, Object? body}) {
  final request = RequestOptions(path: '/auth/login');
  final response = Response<Object?>(
    requestOptions: request,
    statusCode: 429,
    data: body,
    headers: Headers.fromMap({
      if (retryAfter != null) 'retry-after': [retryAfter],
    }),
  );
  return DioException.badResponse(
    statusCode: 429,
    requestOptions: request,
    response: response,
  );
}
