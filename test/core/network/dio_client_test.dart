import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/core/errors/request_failure.dart';
import 'package:soundify/core/network/auth_interceptor.dart';
import 'package:soundify/core/network/dio_client.dart';

void main() {
  final authenticated = Options(extra: {AuthInterceptor.requiresAuthKey: true});
  late Dio dio;
  late _ApiAdapter adapter;
  String? accessToken;

  setUp(() {
    accessToken = 'session-token';
    adapter = _ApiAdapter();
    dio = createDioClient(readAccessToken: () => accessToken)
      ..httpClientAdapter = adapter;
  });

  tearDown(() => dio.close(force: true));

  test(
    'uses the versioned API and reads the current token for each request',
    () async {
      await dio.get<void>('/users/me', options: authenticated);
      accessToken = 'rotated-token';
      await dio.get<void>('/users/me', options: authenticated);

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
      await dio.post<void>('/auth/login');
      await dio.get<void>(
        'https://example.test/tracks',
        options: authenticated,
      );
      accessToken = null;
      await dio.get<void>('/users/me', options: authenticated);

      expect(
        adapter.requests.map((request) => request.headers['authorization']),
        everyElement(isNull),
      );
    },
  );

  test('keeps an explicit Authorization header', () async {
    await dio.post<void>(
      '/auth/logout',
      options: Options(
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
      dio.post<void>('/auth/login'),
      throwsA(
        isA<DioException>().having(
          (exception) => exception.error,
          'failure',
          isA<RequestFailure>()
              .having(
                (failure) => failure.kind,
                'kind',
                RequestFailureKind.response,
              )
              .having((failure) => failure.statusCode, 'status', 429)
              .having((failure) => failure.code, 'code', 'rate_limited')
              .having(
                (failure) => failure.message,
                'message',
                'Try again later',
              )
              .having(
                (failure) => failure.retryAfter,
                'retry delay',
                const Duration(seconds: 45),
              ),
        ),
      ),
    );
  });

  test('reports a timeout without requiring a response body', () async {
    adapter.respond = (options) => throw DioException.connectionTimeout(
      timeout: options.connectTimeout!,
      requestOptions: options,
    );

    await expectLater(
      dio.get<void>('/users/me', options: authenticated),
      throwsA(
        isA<DioException>().having(
          (exception) => exception.error,
          'failure',
          isA<RequestFailure>().having(
            (failure) => failure.kind,
            'kind',
            RequestFailureKind.timeout,
          ),
        ),
      ),
    );
  });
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
