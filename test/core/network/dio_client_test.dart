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
    client = DioClient(readAccessToken: () => accessToken, adapter: adapter);
  });

  tearDown(() => client.close());

  test('sends requests to the versioned API with timeouts', () async {
    await client.request<void>('/users/me');

    final request = adapter.requests.single;
    expect(
      request.uri.toString(),
      'https://soundify.easyfound.ir/api/v1/users/me',
    );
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
    'omits bearer auth on public, external, and tokenless requests',
    () async {
      await client.request<void>('/auth/login');
      await client.request<void>(
        'https://example.test/tracks',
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
