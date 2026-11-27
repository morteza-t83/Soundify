import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/core/network/api_response_transformer.dart';

void main() {
  final transformer = ApiResponseTransformer();
  final options = RequestOptions(
    path: '/users/me',
    responseType: ResponseType.json,
  );

  test('decodes a valid JSON response', () async {
    final body = ResponseBody.fromString(
      '{"id":1}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

    final result = await transformer.transformResponse(options, body);

    expect(result, {'id': 1});
  });

  test(
    'retains status and headers when an error body is malformed JSON',
    () async {
      final body = ResponseBody.fromString(
        'Bad gateway',
        502,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
          'retry-after': ['30'],
        },
      );

      final result = transformer.transformResponse(options, body);

      await expectLater(
        result,
        throwsA(_responseError(DioExceptionType.badResponse, 502, '30')),
      );
    },
  );

  test('retains status and headers when reading a body times out', () async {
    final timeout = DioException.receiveTimeout(
      timeout: const Duration(seconds: 15),
      requestOptions: options,
    );
    final body = ResponseBody(
      Stream<Uint8List>.error(timeout),
      429,
      headers: {
        'retry-after': ['45'],
      },
    );

    final result = transformer.transformResponse(options, body);

    await expectLater(
      result,
      throwsA(_responseError(DioExceptionType.receiveTimeout, 429, '45')),
    );
  });

  test(
    'retains status and headers when a connection closes mid-body',
    () async {
      final body = ResponseBody(
        Stream<Uint8List>.error(
          const HttpException('Connection closed mid-body'),
        ),
        429,
        headers: {
          'retry-after': ['45'],
        },
      );

      final result = transformer.transformResponse(options, body);

      await expectLater(
        result,
        throwsA(_responseError(DioExceptionType.connectionError, 429, '45')),
      );
    },
  );
}

Matcher _responseError(
  DioExceptionType type,
  int statusCode,
  String retryAfter,
) {
  return isA<DioException>()
      .having((error) => error.type, 'type', type)
      .having((error) => error.response?.statusCode, 'status', statusCode)
      .having(
        (error) => error.response?.headers.value('retry-after'),
        'Retry-After',
        retryAfter,
      );
}
