import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/core/errors/request_failure.dart';
import 'package:soundify/core/network/auth_interceptor.dart';
import 'package:soundify/core/network/dio_client.dart';

void main() {
  final authenticated = Options(extra: {AuthInterceptor.requiresAuthKey: true});
  late DioClient client;
  late _RecordingAdapter adapter;
  String? accessToken;

  setUp(() {
    accessToken = 'session-token';
    adapter = _RecordingAdapter();
    client = DioClient(
      baseUrl: 'https://api.example.test/soundify/api/v1',
      readAccessToken: () => accessToken,
      adapter: adapter,
    );
  });

  tearDown(() => client.close());

  test('applies timeouts to API requests', () async {
    await client.request<void>('/users/me');

    final request = adapter.requests.single;
    expect(request.connectTimeout, const Duration(seconds: 10));
    expect(request.sendTimeout, const Duration(seconds: 15));
    expect(request.receiveTimeout, const Duration(seconds: 15));
  });

  test(
    'uses the current bearer token for each authenticated request',
    () async {
      await client.request<void>('/users/me', options: authenticated);
      accessToken = 'rotated-token';
      await client.request<void>('/users/me', options: authenticated);

      expect(
        adapter.requests.map((request) => request.headers['authorization']),
        ['Bearer session-token', 'Bearer rotated-token'],
      );
    },
  );

  test(
    'omits bearer auth outside authenticated requests to the configured origin',
    () async {
      await client.request<void>('/auth/login');
      await client.request<void>(
        'https://soundify.easyfound.ir/api/v1/tracks',
        options: authenticated,
      );
      accessToken = null;
      await client.request<void>('/users/me', options: authenticated);

      expect(
        adapter.requests.map((request) => request.headers['authorization']),
        [null, null, null],
      );
    },
  );

  test('preserves an explicit Authorization header', () async {
    final options = Options(
      method: 'POST',
      extra: {AuthInterceptor.requiresAuthKey: true},
      headers: {'Authorization': 'Bearer captured-token'},
    );

    await client.request<void>('/auth/logout', options: options);

    expect(
      adapter.requests.single.headers['authorization'],
      'Bearer captured-token',
    );
  });

  test('exposes a typed failure instead of a Dio exception', () async {
    adapter.respond = (request) => throw DioException.connectionTimeout(
      timeout: request.connectTimeout!,
      requestOptions: request,
    );

    final result = client.request<void>('/users/me');

    await expectLater(result, throwsA(isA<RequestFailure>()));
  });

  test('refresh requires a session-version reader', () {
    expect(
      () => DioClient(
        baseUrl: 'https://api.example.test/api/v1',
        readAccessToken: () => accessToken,
        refreshAccessToken: (_) async => 'rotated-token',
      ),
      throwsArgumentError,
    );
  });

  for (final suffix in ['', '/']) {
    for (final path in ['/users/me', 'users/me']) {
      test(
        'auth and refresh accept base suffix "$suffix" and "$path"',
        () async {
          var refreshCalls = 0;
          final refreshingClient = DioClient(
            baseUrl: 'https://api.example.test/api/v1$suffix',
            readAccessToken: () => accessToken,
            readSessionVersion: () => 1,
            refreshAccessToken: (failedToken) async {
              expect(failedToken, 'session-token');
              refreshCalls++;
              return accessToken = 'rotated-token';
            },
            adapter: adapter,
          );
          addTearDown(refreshingClient.close);
          adapter.respond = (request) {
            expect(request.uri.path, '/api/v1/users/me');
            final original = adapter.requests.length == 1;
            expect(
              request.headers['authorization'],
              original ? 'Bearer session-token' : 'Bearer rotated-token',
            );
            return ResponseBody.fromString('{}', original ? 401 : 200);
          };

          await refreshingClient.request<Object?>(path, options: authenticated);

          expect(refreshCalls, 1);
          expect(adapter.requests, hasLength(2));
        },
      );
    }
  }

  test('replay preserves raw text decoding for a String request', () async {
    final refreshingClient = DioClient(
      baseUrl: 'https://api.example.test/api/v1',
      readAccessToken: () => accessToken,
      readSessionVersion: () => 1,
      refreshAccessToken: (_) async => accessToken = 'rotated-token',
      adapter: adapter,
    );
    addTearDown(refreshingClient.close);
    adapter.respond = (_) => ResponseBody.fromString(
      '{"value":1}',
      adapter.requests.length == 1 ? 401 : 200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

    final response = await refreshingClient.request<String>(
      '/tracks',
      options: authenticated,
    );

    expect(response.data, '{"value":1}');
    expect(adapter.requests.map((request) => request.responseType), [
      ResponseType.plain,
      ResponseType.plain,
    ]);
    expect(adapter.requests, hasLength(2));
  });

  test('replay preserves JSON decoding for an object request', () async {
    final refreshingClient = DioClient(
      baseUrl: 'https://api.example.test/api/v1',
      readAccessToken: () => accessToken,
      readSessionVersion: () => 1,
      refreshAccessToken: (_) async => accessToken = 'rotated-token',
      adapter: adapter,
    );
    addTearDown(refreshingClient.close);
    adapter.respond = (_) => ResponseBody.fromString(
      '{"value":1}',
      adapter.requests.length == 1 ? 401 : 200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

    final response = await refreshingClient.request<Object?>(
      '/tracks',
      options: authenticated,
    );

    expect(response.data, {'value': 1});
    expect(adapter.requests, hasLength(2));
  });

  for (final change in ['version', 'token', 'ended']) {
    test(
      'the replay request path rejects a session changed by $change',
      () async {
        var sessionVersion = 1;
        final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test/api/v1'))
          ..httpClientAdapter = adapter;
        addTearDown(() => dio.close(force: true));
        dio.interceptors.add(
          AuthInterceptor(
            apiUri: Uri.parse(dio.options.baseUrl),
            readAccessToken: () => accessToken,
            readSessionVersion: () => sessionVersion,
            refreshAccessToken: (_) async => 'session-token',
            replay: (options) {
              switch (change) {
                case 'version':
                  sessionVersion++;
                case 'token':
                  accessToken = 'another-token';
                case 'ended':
                  accessToken = null;
              }
              return dio.fetch<dynamic>(options);
            },
          ),
        );
        adapter.respond = (_) => ResponseBody.fromString('{}', 401);

        await expectLater(
          dio.get<Object?>('/tracks', options: authenticated),
          throwsA(
            isA<DioException>().having(
              (error) => error.type,
              'type',
              DioExceptionType.cancel,
            ),
          ),
        );
        expect(adapter.requests, hasLength(1));
      },
    );
  }
}

class _RecordingAdapter implements HttpClientAdapter {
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
