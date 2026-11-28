import 'package:dio/dio.dart';

import '../../../core/errors/request_failure.dart';
import '../../../core/models/token_pair.dart';
import '../../../core/network/dio_client.dart';
import '../dtos/token_pair_dto.dart';
import '../mappers/token_pair_mapper.dart';
import 'auth_repository.dart';

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._client);

  final DioClient _client;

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
}
