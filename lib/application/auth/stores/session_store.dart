import 'package:flutter/foundation.dart';

import '../../../core/errors/request_failure.dart';
import '../../../core/models/token_pair.dart';
import '../../../data/auth/repositories/auth_repository.dart';
import '../../../data/auth/storage/secure_token_storage.dart';

enum PasswordSignInResult {
  signedIn,
  invalidCredentials,
  accountNotVerified,
  accountDisabled,
  connectionFailed,
  failed,
}

class SessionStore extends ChangeNotifier {
  SessionStore(this._authRepository, this._tokenStorage);

  final AuthRepository _authRepository;
  final SecureTokenStorage _tokenStorage;
  TokenPair? _tokens;
  bool _signingIn = false;
  bool _disposed = false;

  bool get isSignedIn => _tokens != null;
  String? get accessToken => _tokens?.accessToken;

  Future<PasswordSignInResult> signIn({
    required String email,
    required String password,
  }) async {
    if (_disposed || _signingIn || isSignedIn) {
      return PasswordSignInResult.failed;
    }
    _signingIn = true;
    try {
      final tokens = await _authRepository.signIn(
        email: email,
        password: password,
      );
      if (_disposed) return PasswordSignInResult.failed;
      await _tokenStorage.save(tokens);
      if (_disposed) return PasswordSignInResult.failed;
      _tokens = tokens;
      notifyListeners();
      return PasswordSignInResult.signedIn;
    } on RequestFailure catch (failure) {
      return switch (failure) {
        RequestFailure(code: 'invalid_credentials') ||
        RequestFailure(
          statusCode: 401,
        ) => PasswordSignInResult.invalidCredentials,
        RequestFailure(code: 'account_not_verified') =>
          PasswordSignInResult.accountNotVerified,
        RequestFailure(code: 'account_disabled') =>
          PasswordSignInResult.accountDisabled,
        RequestFailure(kind: RequestFailureKind.connection) ||
        RequestFailure(
          kind: RequestFailureKind.timeout,
        ) => PasswordSignInResult.connectionFailed,
        _ => PasswordSignInResult.failed,
      };
    } on Exception {
      return PasswordSignInResult.failed;
    } finally {
      _signingIn = false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
