import 'package:flutter/foundation.dart';

import '../../../core/errors/request_failure.dart';
import '../../../core/models/device_security_status.dart';
import '../../../core/models/token_pair.dart';
import '../../../data/auth/repositories/auth_repository.dart';
import '../../../data/auth/storage/secure_token_storage.dart';
import '../services/device_security_service.dart';

enum PasswordSignInResult {
  signedIn,
  cancelled,
  invalidCredentials,
  accountNotVerified,
  accountDisabled,
  connectionFailed,
  failed,
}

class SessionStore extends ChangeNotifier {
  SessionStore(this._authRepository, this._tokenStorage, this._deviceSecurity);

  final AuthRepository _authRepository;
  final SecureTokenStorage _tokenStorage;
  final DeviceSecurityService _deviceSecurity;
  TokenPair? _tokens;
  bool _signingIn = false;
  bool _disposed = false;

  bool get isSignedIn => _tokens != null;
  String? get accessToken => _tokens?.accessToken;

  Future<PasswordSignInResult> signIn({
    required String email,
    required String password,
    required bool Function() isAttemptActive,
    required Future<bool> Function(DeviceSecurityStatus) confirmDeviceWarning,
    void Function(DeviceSecurityStatus)? onDeviceStatus,
  }) async {
    bool attemptIsActive() => !_disposed && isAttemptActive();

    if (!attemptIsActive() || _signingIn || isSignedIn) {
      return PasswordSignInResult.failed;
    }
    _signingIn = true;
    try {
      final canProceed = await _deviceSecurity.canProceedWithSignIn(
        isAttemptActive: attemptIsActive,
        confirmWarning: confirmDeviceWarning,
        onStatus: onDeviceStatus,
      );
      if (_disposed) return PasswordSignInResult.failed;
      if (!canProceed || !attemptIsActive()) {
        return PasswordSignInResult.cancelled;
      }

      final tokens = await _authRepository.signIn(
        email: email,
        password: password,
      );
      if (!attemptIsActive()) return PasswordSignInResult.cancelled;
      try {
        await _tokenStorage.save(tokens);
      } finally {
        if (!attemptIsActive()) await _tokenStorage.clear();
      }
      if (_disposed) return PasswordSignInResult.failed;
      if (!attemptIsActive()) return PasswordSignInResult.cancelled;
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
