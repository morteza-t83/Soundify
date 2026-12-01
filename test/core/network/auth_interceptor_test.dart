import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/application/auth/services/device_security_service.dart';
import 'package:soundify/application/auth/stores/session_store.dart';
import 'package:soundify/core/errors/request_failure.dart';
import 'package:soundify/core/models/device_security_status.dart';
import 'package:soundify/core/models/token_pair.dart';
import 'package:soundify/core/network/auth_interceptor.dart';
import 'package:soundify/core/network/dio_client.dart';
import 'package:soundify/data/auth/adapters/device_security_checker.dart';
import 'package:soundify/data/auth/repositories/api_auth_repository.dart';
import 'package:soundify/data/auth/storage/secure_token_storage.dart';

void main() {
  late _SessionFixture fixture;

  setUp(() async {
    fixture = _SessionFixture();
    addTearDown(fixture.dispose);
    await fixture.signIn();
  });

  test(
    'sign-out blocks a late refresh from saving or replaying old requests',
    () async {
      final request = fixture.request('/tracks');
      final failed = expectLater(request, throwsA(isA<RequestFailure>()));
      await fixture.adapter.waitForCount(2);
      fixture.adapter.requests[1].respond(401);
      await fixture.adapter.waitForCount(3);

      final signOut = fixture.store.signOut();
      expect(fixture.store.isSignedIn, isFalse);
      expect(fixture.store.accessToken, isNull);
      await signOut;
      expect(fixture.storage.saved, isNull);
      await fixture.adapter.waitForCount(4);
      final logout = fixture.adapter.requests[3];
      expect(logout.options.uri.path, '/api/v1/auth/logout');
      expect(logout.options.method, 'POST');
      expect(logout.options.headers['authorization'], 'Bearer access');
      expect(logout.options.data, {'refresh': 'refresh'});
      logout.respond(401);
      fixture.completeRefresh();
      await failed;

      expect(fixture.store.isSignedIn, isFalse);
      expect(fixture.storage.saved, isNull);
      expect(fixture.storage.saves, 1);
      expect(fixture.adapter.requests, hasLength(4));
      expect(fixture.refreshRequests, hasLength(1));
      await fixture.store.signOut();
      expect(fixture.adapter.requests, hasLength(4));
    },
  );

  test(
    'concurrent 401s share refresh and each replay uses rotated auth',
    () async {
      final first = fixture.request('/tracks', data: {'value': 1});
      final second = fixture.request('/users/me');
      await fixture.adapter.waitForCount(3);
      fixture.adapter.requests[1].respond(401);
      fixture.adapter.requests[2].respond(401);
      await fixture.adapter.waitForCount(4);
      final refresh = fixture.adapter.requests[3];
      expect(refresh.options.uri.path, '/api/v1/auth/token/refresh');
      expect(refresh.options.data, {'refresh': 'refresh'});
      expect(refresh.options.headers['authorization'], isNull);
      fixture.completeRefresh();
      await fixture.adapter.waitForCount(6);
      for (final path in ['/tracks', '/users/me']) {
        final requests = fixture.adapter.requests.where(
          (request) => request.options.uri.path == '/api/v1$path',
        );
        expect(requests, hasLength(2));
        final replay = requests.last;
        expect(replay.options.headers['authorization'], 'Bearer rotated');
        expect(replay.options.data, path == '/tracks' ? {'value': 1} : null);
        replay.respond(200);
      }
      await Future.wait([first, second]);
      expect(fixture.storage.saved?.accessToken, 'rotated');
      expect(fixture.storage.saved?.refreshToken, 'rotated-refresh');
      expect(fixture.storage.saves, 2);
      expect(fixture.refreshRequests, hasLength(1));
      expect(fixture.adapter.requests, hasLength(6));
    },
  );

  test('late 401 uses the replacement without another refresh', () async {
    final first = fixture.request('/tracks');
    final late = fixture.request('/users/me');
    await fixture.adapter.waitForCount(3);
    fixture.adapter.requests[1].respond(401);
    await fixture.adapter.waitForCount(4);
    fixture.completeRefresh();
    await fixture.adapter.waitForCount(5);
    fixture.adapter.requests[4].respond(200);
    await first;
    fixture.adapter.requests[2].respond(401);
    await fixture.adapter.waitForCount(6);
    expect(
      fixture.adapter.requests[5].options.headers['authorization'],
      'Bearer rotated',
    );
    fixture.adapter.requests[5].respond(200);
    await late;
    expect(fixture.refreshRequests, hasLength(1));
  });

  test(
    'a replayed 401 is returned without a second replay or refresh',
    () async {
      final request = fixture.request('/tracks');
      final failed = expectLater(request, throwsA(isA<RequestFailure>()));
      await fixture.adapter.waitForCount(2);
      fixture.adapter.requests[1].respond(401);
      await fixture.adapter.waitForCount(3);
      fixture.completeRefresh();
      await fixture.adapter.waitForCount(4);
      fixture.adapter.requests[3].respond(401);
      await failed;
      expect(fixture.refreshRequests, hasLength(1));
      expect(fixture.adapter.requests, hasLength(4));
    },
  );

  for (final kind in [
    RequestFailureKind.timeout,
    RequestFailureKind.connection,
    RequestFailureKind.response,
  ]) {
    test(
      'temporary ${kind.name} failure preserves tokens and allows retry',
      () async {
        final first = fixture.request('/tracks');
        final second = fixture.request('/users/me');
        final failures = [
          expectLater(
            first,
            throwsA(
              isA<RequestFailure>().having(
                (failure) => failure.kind,
                'kind',
                kind,
              ),
            ),
          ),
          expectLater(
            second,
            throwsA(
              isA<RequestFailure>().having(
                (failure) => failure.kind,
                'kind',
                kind,
              ),
            ),
          ),
        ];
        await fixture.adapter.waitForCount(3);
        fixture.adapter.requests[1].respond(401);
        fixture.adapter.requests[2].respond(401);
        await fixture.adapter.waitForCount(4);
        final refresh = fixture.adapter.requests[3];
        switch (kind) {
          case RequestFailureKind.timeout:
            refresh.result.completeError(
              DioException.connectionTimeout(
                timeout: const Duration(seconds: 10),
                requestOptions: refresh.options,
              ),
            );
          case RequestFailureKind.connection:
            refresh.result.completeError(
              DioException.connectionError(
                requestOptions: refresh.options,
                reason: 'offline',
              ),
            );
          default:
            refresh.respond(503);
        }
        await Future.wait(failures);
        expect(fixture.store.isSignedIn, isTrue);
        expect(fixture.storage.saved?.accessToken, 'access');
        expect(fixture.storage.clears, 0);
        expect(fixture.refreshRequests, hasLength(1));

        final retry = fixture.request('/tracks');
        await fixture.adapter.waitForCount(5);
        fixture.adapter.requests[4].respond(401);
        await fixture.adapter.waitForCount(6);
        fixture.completeRefresh();
        await fixture.adapter.waitForCount(7);
        fixture.adapter.requests[6].respond(200);
        await retry;
        expect(fixture.refreshRequests, hasLength(2));
      },
    );
  }

  for (final status in [401, 403]) {
    test(
      'refresh $status clears saved session without logout or replay',
      () async {
        final request = fixture.request('/tracks');
        final failed = expectLater(
          request,
          throwsA(
            isA<RequestFailure>().having(
              (failure) => failure.statusCode,
              'status',
              status,
            ),
          ),
        );
        await fixture.adapter.waitForCount(2);
        fixture.adapter.requests[1].respond(401);
        await fixture.adapter.waitForCount(3);
        fixture.adapter.requests[2].respond(status);
        await failed;
        expect(fixture.store.isSignedIn, isFalse);
        expect(fixture.store.accessToken, isNull);
        expect(fixture.storage.saved, isNull);
        expect(fixture.storage.clears, 1);
        expect(fixture.adapter.requests, hasLength(3));
      },
    );
  }

  test(
    'storage deletion failure preserves refresh rejection metadata',
    () async {
      fixture.storage.clearFailure = Exception('Storage unavailable');
      final request = fixture.request('/tracks');
      final failed = expectLater(
        request,
        throwsA(
          isA<RequestFailure>()
              .having((failure) => failure.statusCode, 'status', 403)
              .having((failure) => failure.code, 'code', 'invalid_refresh')
              .having(
                (failure) => failure.retryAfter,
                'retryAfter',
                const Duration(seconds: 7),
              ),
        ),
      );
      await fixture.adapter.waitForCount(2);
      fixture.adapter.requests[1].respond(401);
      await fixture.adapter.waitForCount(3);
      fixture.refreshRequests.single.respond(403, {
        'error': {
          'code': 'invalid_refresh',
          'details': {'retry_after': 7},
        },
      });

      await failed;
      expect(fixture.store.isSignedIn, isFalse);
      expect(fixture.storage.clears, 1);
      expect(fixture.adapter.requests, hasLength(3));
    },
  );

  test(
    'late failures from an invalidated session cannot use a new session',
    () async {
      final first = fixture.request('/tracks');
      final late = fixture.request('/users/me');
      final firstFailure = expectLater(first, throwsA(isA<RequestFailure>()));
      final lateFailure = expectLater(late, throwsA(isA<RequestFailure>()));
      await fixture.adapter.waitForCount(3);
      fixture.adapter.requests[1].respond(401);
      await fixture.adapter.waitForCount(4);
      fixture.adapter.requests[3].respond(401);
      await firstFailure;
      await fixture.signIn();
      fixture.adapter.requests[2].respond(401);
      await lateFailure;
      expect(fixture.store.isSignedIn, isTrue);
      expect(fixture.adapter.requests, hasLength(5));
      expect(fixture.refreshRequests, hasLength(1));
    },
  );

  test('excluded requests never refresh', () async {
    for (final path in [
      '/auth/token/refresh',
      '/auth/logout',
      'https://other.test/api/v1/tracks',
      'https://api.test/outside/tracks',
    ]) {
      final count = fixture.adapter.requests.length;
      final request = fixture.request(path);
      final failed = expectLater(request, throwsA(isA<RequestFailure>()));
      await fixture.adapter.waitForCount(count + 1);
      fixture.adapter.requests.last.respond(401);
      await failed;
      expect(fixture.adapter.requests, hasLength(count + 1));
    }
    expect(fixture.storage.saves, 1);
  });
}

class _SessionFixture {
  _SessionFixture() {
    client = DioClient(
      baseUrl: 'https://api.test/api/v1',
      readAccessToken: () => store.accessToken,
      refreshAccessToken: (token) => store.refreshAccessToken(token),
      readSessionVersion: () => store.sessionVersion,
      adapter: adapter,
    );
    store = SessionStore(
      ApiAuthRepository(client),
      storage,
      const DeviceSecurityService(_DeviceSecurityChecker()),
    );
  }

  final adapter = _ControlledAdapter();
  final storage = _TokenStorage();
  late final DioClient client;
  late final SessionStore store;

  Iterable<_PendingRequest> get refreshRequests => adapter.requests.where(
    (request) => request.options.uri.path.endsWith('/auth/token/refresh'),
  );

  void completeRefresh() {
    refreshRequests.last.respond(200, {
      'access': 'rotated',
      'refresh': 'rotated-refresh',
    });
  }

  Future<void> signIn() async {
    expect(
      await store.signIn(
        email: 'listener@example.com',
        password: 'password',
        isAttemptActive: () => true,
        confirmDeviceWarning: (_) async => fail('Unexpected device warning'),
      ),
      PasswordSignInResult.signedIn,
    );
  }

  Future<Response<Object?>> request(String path, {Object? data}) =>
      client.request<Object?>(
        path,
        data: data,
        options: Options(extra: {AuthInterceptor.requiresAuthKey: true}),
      );

  void dispose() {
    store.dispose();
    client.close();
  }
}

class _PendingRequest {
  _PendingRequest(this.options);

  final RequestOptions options;
  final result = Completer<ResponseBody>();

  void respond(int status, [Object body = const {}]) {
    result.complete(
      ResponseBody.fromString(
        jsonEncode(body),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      ),
    );
  }
}

class _ControlledAdapter implements HttpClientAdapter {
  final requests = <_PendingRequest>[];
  final _waiters = <int, Completer<void>>{};

  Future<void> waitForCount(int count) {
    if (requests.length >= count) return Future.value();
    return (_waiters[count] ??= Completer<void>()).future;
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    final request = _PendingRequest(options);
    requests.add(request);
    _waiters.remove(requests.length)?.complete();
    if (options.uri.path.endsWith('/auth/login')) {
      request.respond(200, {'access': 'access', 'refresh': 'refresh'});
    }
    return request.result.future;
  }

  @override
  void close({bool force = false}) {}
}

class _TokenStorage implements SecureTokenStorage {
  bool restorationBlocked = false;
  @override
  Future<bool> isRestorationBlocked() async => restorationBlocked;
  @override
  Future<void> blockRestoration(bool blocked) async {
    restorationBlocked = blocked;
  }

  @override
  Future<TokenPair?> read() async => null;

  TokenPair? saved;
  int saves = 0;
  int clears = 0;
  Exception? clearFailure;

  @override
  Future<void> save(TokenPair tokens) async {
    saved = tokens;
    saves++;
  }

  @override
  Future<void> clear() async {
    clears++;
    if (clearFailure case final failure?) throw failure;
    saved = null;
  }
}

class _DeviceSecurityChecker implements DeviceSecurityChecker {
  const _DeviceSecurityChecker();

  @override
  Future<DeviceSecurityStatus> checkStatus() async =>
      DeviceSecurityStatus.noIssuesDetected;
}
