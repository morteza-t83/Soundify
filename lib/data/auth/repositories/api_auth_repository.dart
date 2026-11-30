import 'package:dio/dio.dart';

import '../../../core/errors/request_failure.dart';
import '../../../core/models/token_pair.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/network/auth_interceptor.dart';
import '../../../core/network/dio_client.dart';
import '../dtos/token_pair_dto.dart';
import '../dtos/code_delivery_dto.dart';
import '../mappers/token_pair_mapper.dart';
import '../dtos/user_profile_dto.dart';
import '../mappers/user_profile_mapper.dart';
import 'auth_repository.dart';

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._client);

  final DioClient _client;

  @override
  Future<UserProfile> getProfile() async {
    final response = await _client.request<Object?>(
      '/users/me',
      options: Options(extra: {AuthInterceptor.requiresAuthKey: true}),
    );
    try {
      return mapUserProfile(UserProfileDto.fromJson(response.data));
    } on FormatException {
      throw RequestFailure(
        kind: RequestFailureKind.unexpected,
        statusCode: response.statusCode,
      );
    }
  }

  @override
  Future<Duration?> register({
    required String username,
    required String email,
    required String password,
  }) async {
    final response = await _client.request<Object?>(
      '/auth/register',
      data: {'username': username, 'email': email, 'password': password},
      options: Options(method: 'POST'),
    );
    return _decodeResendDelay(response);
  }

  @override
  Future<Duration?> requestVerificationCode(String email) async {
    final response = await _client.request<Object?>(
      '/auth/otp/request',
      data: {'email': email},
      options: Options(method: 'POST'),
    );
    return _decodeResendDelay(response);
  }

  @override
  Future<void> verifyEmail({
    required String email,
    required String code,
  }) async {
    await _client.request<Object?>(
      '/auth/otp/verify',
      data: {'email': email, 'code': code},
      options: Options(method: 'POST'),
    );
  }

  @override
  Future<Duration?> requestPasswordReset(String email) async {
    final response = await _client.request<Object?>(
      '/auth/password/reset/request',
      data: {'email': email},
      options: Options(method: 'POST'),
    );
    return _decodeResendDelay(response);
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    await _client.request<Object?>(
      '/auth/password/reset/confirm',
      data: {'email': email, 'code': code, 'new_password': newPassword},
      options: Options(method: 'POST'),
    );
  }

  Duration? _decodeResendDelay(Response<Object?> response) {
    return CodeDeliveryDto.fromJson(response.data).resendAfter;
  }

  @override
  Future<TokenPair> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _client.request<Object?>(
      '/auth/login',
      data: {'email': email, 'password': password},
      options: Options(method: 'POST'),
    );
    return _decodeTokens(response);
  }

  @override
  Future<TokenPair> refreshSession(String refreshToken) async {
    final response = await _client.request<Object?>(
      '/auth/token/refresh',
      data: {'refresh': refreshToken},
      options: Options(method: 'POST'),
    );
    return _decodeTokens(response);
  }

  TokenPair _decodeTokens(Response<Object?> response) {
    try {
      return mapTokenPair(TokenPairDto.fromJson(response.data));
    } on FormatException {
      throw RequestFailure(
        kind: RequestFailureKind.unexpected,
        statusCode: response.statusCode,
      );
    }
  }

  @override
  Future<void> signOut(TokenPair tokens) async {
    await _client.request<Object?>(
      '/auth/logout',
      data: {'refresh': tokens.refreshToken},
      options: Options(
        method: 'POST',
        headers: {'authorization': 'Bearer ${tokens.accessToken}'},
      ),
    );
  }
}
