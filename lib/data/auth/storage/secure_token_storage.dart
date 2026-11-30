import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/models/token_pair.dart';

class SecureTokenStorage {
  const SecureTokenStorage(this._storage);

  static const _tokenPairKey = 'auth.token_pair';

  final FlutterSecureStorage _storage;

  Future<TokenPair?> read() async {
    final value = await _storage.read(key: _tokenPairKey);
    if (value == null) return null;
    try {
      final json = jsonDecode(value) as Map<String, dynamic>;
      return TokenPair(
        accessToken: json['access'] as String,
        refreshToken: json['refresh'] as String,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<void> clear() => _storage.delete(key: _tokenPairKey);

  Future<void> save(TokenPair tokens) => _storage.write(
    key: _tokenPairKey,
    value: jsonEncode({
      'access': tokens.accessToken,
      'refresh': tokens.refreshToken,
    }),
  );
}
