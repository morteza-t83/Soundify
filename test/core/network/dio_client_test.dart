import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/core/errors/request_failure.dart';
import 'package:soundify/core/network/auth_interceptor.dart';
import 'package:soundify/core/network/dio_client.dart';

void main() {
  final authenticated = Options(extra: {AuthInterceptor.requiresAuthKey: true});
  final post = Options(method: 'POST');
  final now = DateTime.utc(2026, 11, 27, 12);
  late DioClient client;
  late _ApiAdapter adapter;
  String? accessToken;

  setUp(() {
    accessToken = 'session-token';
    adapter = _ApiAdapter();
    client = DioClient(
      readAccessToken: () => accessToken,
      adapter: adapter,
      now: () => now,
    );
  });

  tearDown(() => client.close());

  test(
    'uses the versioned API and reads the current token for each request',
    () async {
      await client.request<void>('/users/me', options: authenticated);
      accessToken = 'rotated-token';
      await client.request<void>('/users/me', options: authenticated);

      expect(
        adapter.requests.first.uri.toString(),
        'https://soundify.easyfound.ir/api/v1/users/me',
      );
      expect(
        adapter.requests.map((request) => request.headers['authorization']),
        ['Bearer session-token', 'Bearer rotated-token'],
      );
    },
  );

  test(
    'does not attach a token to public, external, or tokenless requests',
    () async {
      await client.request<void>('/auth/login', options: post);
      await client.request<void>(
        'https://example.test/tracks',
        options: authenticated,
      );
      accessToken = null;
      await client.request<void>('/users/me', options: authenticated);

      expect(
        adapter.requests.map((request) => request.headers['authorization']),
        everyElement(isNull),
      );
    },
  );

  test('keeps an explicit Authorization header', () async {
    await client.request<void>(
      '/auth/logout',
      options: Options(
        method: 'POST',
        extra: {AuthInterceptor.requiresAuthKey: true},
        headers: {'Authorization': 'Bearer captured-token'},
      ),
    );

    expect(
      adapter.requests.single.headers['authorization'],
      'Bearer captured-token',
    );
  });

  test('preserves status, server error, and retry delay', () async {
    adapter.respond = (_) => ResponseBody.fromString(
      '{"error":{"code":"rate_limited","message":"Try again later","details":{}}}',
      429,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        'retry-after': ['45'],
      },
    );

    await expectLater(
      client.request<void>('/auth/login', options: post),
      throwsA(
        isA<RequestFailure>()
            .having(
              (failure) => failure.kind,
              'kind',
              RequestFailureKind.response,
            )
            .having((failure) => failure.statusCode, 'status', 429)
            .having((failure) => failure.code, 'code', 'rate_limited')
            .having((failure) => failure.message, 'message', 'Try again later')
            .having(
              (failure) => failure.retryAfter,
              'retry delay',
              const Duration(seconds: 45),
            ),
      ),
    );
  });

  test(
    'preserves status and headers when an error body is malformed JSON',
    () async {
      adapter.respond = (_) => ResponseBody.fromString(
        'Bad gateway',
        502,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
          'retry-after': ['30'],
        },
      );

      await expectLater(
        client.request<void>('/users/me', options: authenticated),
        throwsA(
          isA<RequestFailure>()
              .having(
                (failure) => failure.kind,
                'kind',
                RequestFailureKind.response,
              )
              .having((failure) => failure.statusCode, 'status', 502)
              .having(
                (failure) => failure.retryAfter,
                'retry delay',
                const Duration(seconds: 30),
              ),
        ),
      );
    },
  );

  for (final retryHeader in [
    'Fri, 27 Nov 2026 12:10:00 GMT',
    'Friday, 27-Nov-26 12:10:00 GMT',
    'Fri Nov 27 12:10:00 2026',
  ]) {
    test('parses HTTP-date Retry-After $retryHeader', () async {
      adapter.respond = (_) => ResponseBody.fromString(
        '',
        429,
        headers: {
          'retry-after': [retryHeader],
        },
      );

      await expectLater(
        client.request<void>('/auth/login', options: post),
        throwsA(
          isA<RequestFailure>().having(
            (failure) => failure.retryAfter,
            'retry delay',
            const Duration(minutes: 10),
          ),
        ),
      );
    });
  }

  for (final retryHeader in [
    '-1',
    'invalid',
    '0xff',
    '9223372036854775807',
    'Wed, 31 Feb 2027 12:00:00 GMT',
    'Fri, 27 Nov 26 12:10:00 GMT',
    'Fri, 27 Nov 2026 1:10:00 GMT',
  ]) {
    test(
      'uses the body retry delay when Retry-After is $retryHeader',
      () async {
        adapter.respond = (_) => ResponseBody.fromString(
          '{"error":{"details":{"retry_after":60}}}',
          429,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
            'retry-after': [retryHeader],
          },
        );

        await expectLater(
          client.request<void>('/auth/login', options: post),
          throwsA(
            isA<RequestFailure>().having(
              (failure) => failure.retryAfter,
              'retry delay',
              const Duration(seconds: 60),
            ),
          ),
        );
      },
    );
  }

  test('reports a timeout without requiring a response body', () async {
    adapter.respond = (options) => throw DioException.connectionTimeout(
      timeout: options.connectTimeout!,
      requestOptions: options,
    );

    await expectLater(
      client.request<void>('/users/me', options: authenticated),
      throwsA(
        isA<RequestFailure>().having(
          (failure) => failure.kind,
          'kind',
          RequestFailureKind.timeout,
        ),
      ),
    );
  });

  test('preserves response metadata when reading the body times out', () async {
    adapter.respond = (options) => ResponseBody(
      Stream<Uint8List>.error(
        DioException.receiveTimeout(
          timeout: options.receiveTimeout!,
          requestOptions: options,
        ),
      ),
      429,
      headers: {
        'retry-after': ['45'],
      },
    );

    await expectLater(
      client.request<void>('/auth/login', options: post),
      throwsA(
        isA<RequestFailure>()
            .having(
              (failure) => failure.kind,
              'kind',
              RequestFailureKind.timeout,
            )
            .having((failure) => failure.statusCode, 'status', 429)
            .having(
              (failure) => failure.retryAfter,
              'retry delay',
              const Duration(seconds: 45),
            ),
      ),
    );
  });

  test(
    'preserves response metadata when the connection closes mid-body',
    () async {
      adapter.respond = (_) => ResponseBody(
        Stream<Uint8List>.error(
          const HttpException('Connection closed mid-body'),
        ),
        429,
        headers: {
          'retry-after': ['45'],
        },
      );

      await expectLater(
        client.request<void>('/auth/login', options: post),
        throwsA(
          isA<RequestFailure>()
              .having(
                (failure) => failure.kind,
                'kind',
                RequestFailureKind.connection,
              )
              .having((failure) => failure.statusCode, 'status', 429)
              .having(
                (failure) => failure.retryAfter,
                'retry delay',
                const Duration(seconds: 45),
              ),
        ),
      );
    },
  );
}

class _ApiAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  ResponseBody Function(RequestOptions) respond = (_) =>
      ResponseBody.fromString('', 204);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}
