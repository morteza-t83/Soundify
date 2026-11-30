import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/core/network/dio_client.dart';
import 'package:soundify/data/auth/repositories/api_auth_repository.dart';

void main() {
  test('profile reads authenticated account information', () async {
    final adapter = _Adapter()
      ..body =
          '{"id":7,"username":"listener",'
          '"email":"listener@example.com","display_name":"Listener",'
          '"avatar_url":null,"is_verified":true,'
          '"created_at":"2026-11-13 12:00:00"}';
    final client = DioClient(
      baseUrl: 'https://example.test/api/v1',
      readAccessToken: () => 'access',
      adapter: adapter,
    );
    addTearDown(client.close);

    final profile = await ApiAuthRepository(client).getProfile();

    expect(adapter.request.uri.path, '/api/v1/users/me');
    expect(adapter.request.method, 'GET');
    expect(adapter.request.headers['authorization'], 'Bearer access');
    expect(profile.id, 7);
    expect(profile.username, 'listener');
    expect(profile.email, 'listener@example.com');
    expect(profile.displayName, 'Listener');
    expect(profile.isVerified, isTrue);
  });

  test(
    'password recovery uses its own public endpoints and payloads',
    () async {
      final adapter = _Adapter();
      final client = DioClient(
        baseUrl: 'https://example.test/api/v1',
        readAccessToken: () => 'unused-token',
        adapter: adapter,
      );
      addTearDown(client.close);
      final repository = ApiAuthRepository(client);
      expect(
        await repository.requestPasswordReset('listener@example.com'),
        const Duration(seconds: 25),
      );
      expect(adapter.request.uri.path, '/api/v1/auth/password/reset/request');
      expect(adapter.request.method, 'POST');
      expect(adapter.request.data, {'email': 'listener@example.com'});
      expect(adapter.request.headers['authorization'], isNull);
      await repository.resetPassword(
        email: 'listener@example.com',
        code: '012345',
        newPassword: 'new-password',
      );
      expect(adapter.request.uri.path, '/api/v1/auth/password/reset/confirm');
      expect(adapter.request.method, 'POST');
      expect(adapter.request.data, {
        'email': 'listener@example.com',
        'code': '012345',
        'new_password': 'new-password',
      });
      expect(adapter.request.headers['authorization'], isNull);
    },
  );

  for (final body in [
    '{}',
    '{"resend_after":0}',
    '{"resend_after":-1}',
    '{"resend_after":"bad"}',
  ]) {
    test('optional resend metadata is decoded safely: $body', () async {
      final adapter = _Adapter()..body = body;
      final client = DioClient(
        baseUrl: 'https://example.test/api/v1',
        readAccessToken: () => null,
        adapter: adapter,
      );
      addTearDown(client.close);
      final wait = await ApiAuthRepository(client)
          .requestVerificationCode('listener@example.com');
      expect(wait, body == '{"resend_after":0}' ? Duration.zero : null);
    });
  }

  test(
    'verification and resend use separate unauthenticated OTP endpoints',
    () async {
      final adapter = _Adapter();
      final client = DioClient(
        baseUrl: 'https://example.test/api/v1',
        readAccessToken: () => 'unused-token',
        adapter: adapter,
      );
      addTearDown(client.close);
      final repository = ApiAuthRepository(client);

      await repository.verifyEmail(
        email: 'listener@example.com',
        code: '012345',
      );
      expect(adapter.request.uri.path, '/api/v1/auth/otp/verify');
      expect(adapter.request.data, {
        'email': 'listener@example.com',
        'code': '012345',
      });
      expect(adapter.request.headers['authorization'], isNull);

      expect(
        await repository.requestVerificationCode('listener@example.com'),
        const Duration(seconds: 25),
      );
      expect(adapter.request.uri.path, '/api/v1/auth/otp/request');
      expect(adapter.request.data, {'email': 'listener@example.com'});
      expect(adapter.request.method, 'POST');
      expect(adapter.request.headers['authorization'], isNull);
    },
  );

  test(
    'registration posts credentials and reads the optional resend wait',
    () async {
      final adapter = _Adapter();
      final client = DioClient(
        baseUrl: 'https://example.test/api/v1',
        readAccessToken: () => 'unused-token',
        adapter: adapter,
      );
      addTearDown(client.close);
      final repository = ApiAuthRepository(client);

      final wait = await repository.register(
        username: 'listener',
        email: 'listener@example.com',
        password: 'password',
      );

      expect(wait, const Duration(seconds: 25));
      expect(adapter.request.uri.path, '/api/v1/auth/register');
      expect(adapter.request.method, 'POST');
      expect(adapter.request.data, {
        'username': 'listener',
        'email': 'listener@example.com',
        'password': 'password',
      });
      expect(adapter.request.headers['authorization'], isNull);
    },
  );
}

class _Adapter implements HttpClientAdapter {
  late RequestOptions request;
  String body = '{"resend_after":25}';

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    return ResponseBody.fromString(
      body,
      201,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
