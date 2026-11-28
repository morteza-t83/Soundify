import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/models/token_pair.dart';

class SecureTokenStorage {
  const SecureTokenStorage(this._storage);

  static const _tokenPairKey = 'auth.token_pair';

  final FlutterSecureStorage _storage;

  Future<void> clear() => _storage.delete(key: _tokenPairKey);

  Future<void> save(TokenPair tokens) => _storage.write(
    key: _tokenPairKey,
    value: jsonEncode({
      'access': tokens.accessToken,
      'refresh': tokens.refreshToken,
    }),
  );
}
