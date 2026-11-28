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
  bool _invalidating = false;
  Future<String?>? _refreshInFlight;
  int _sessionVersion = 0;

  bool get isSignedIn => _tokens != null;
  String? get accessToken => _disposed ? null : _tokens?.accessToken;
  int get sessionVersion => _sessionVersion;

  Future<PasswordSignInResult> signIn({
    required String email,
    required String password,
    required bool Function() isAttemptActive,
    required Future<bool> Function(DeviceSecurityStatus) confirmDeviceWarning,
    void Function(DeviceSecurityStatus)? onDeviceStatus,
  }) async {
    bool attemptIsActive() => !_disposed && isAttemptActive();

    if (!attemptIsActive() || _signingIn || _invalidating || isSignedIn) {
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
        if (!_disposed && !isAttemptActive()) await _tokenStorage.clear();
      }
      if (_disposed) return PasswordSignInResult.failed;
      if (!attemptIsActive()) return PasswordSignInResult.cancelled;
      _tokens = tokens;
      _sessionVersion++;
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

  Future<String?> refreshAccessToken(String failedAccessToken) {
    final tokens = _tokens;
    if (_disposed || tokens == null) return Future.value();
    if (tokens.accessToken != failedAccessToken) {
      return Future.value(tokens.accessToken);
    }
    return _refreshInFlight ??= _refreshSession(tokens);
  }

  Future<String?> _refreshSession(TokenPair previousTokens) async {
    try {
      final tokens = await _authRepository.refreshSession(
        previousTokens.refreshToken,
      );
      if (_disposed || !identical(_tokens, previousTokens)) return null;
      try {
        await _tokenStorage.save(tokens);
      } finally {
        if (!identical(_tokens, previousTokens)) {
          await _tokenStorage.clear();
        }
      }
      if (_disposed || !identical(_tokens, previousTokens)) return null;
      _tokens = tokens;
      notifyListeners();
      return tokens.accessToken;
    } on RequestFailure catch (failure, stackTrace) {
      if ((failure.statusCode == 401 || failure.statusCode == 403) &&
          !_disposed &&
          identical(_tokens, previousTokens)) {
        _invalidating = true;
        _tokens = null;
        _sessionVersion++;
        notifyListeners();
        try {
          await _tokenStorage.clear();
        } catch (_) {
          Error.throwWithStackTrace(failure, stackTrace);
        } finally {
          _invalidating = false;
        }
      }
      rethrow;
    } finally {
      _refreshInFlight = null;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
