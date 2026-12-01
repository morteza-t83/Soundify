import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/errors/request_failure.dart';
import '../../../core/models/device_security_status.dart';
import '../../../core/models/token_pair.dart';
import '../../../data/auth/repositories/auth_repository.dart';
import '../../../data/auth/storage/secure_token_storage.dart';
import '../services/device_security_service.dart';
import '../services/biometric_sign_in_service.dart';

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
  SessionStore(
    this._authRepository,
    this._tokenStorage,
    this._deviceSecurity, {
    this._biometrics,
  });

  final AuthRepository _authRepository;
  final SecureTokenStorage _tokenStorage;
  final DeviceSecurityService _deviceSecurity;
  final BiometricSignInService? _biometrics;
  TokenPair? _savedTokens;
  bool _unlocked = false;
  bool get canRetryBiometrics => _savedTokens != null;

  Future<void> loadSavedSession() async {
    try {
      if (await _tokenStorage.isRestorationBlocked() ||
          await _biometrics?.isEnabled() != true ||
          await _biometrics?.isAvailable() != true) {
        return;
      }
      final version = _sessionVersion;
      final tokens = await _tokenStorage.read();
      if (!_disposed &&
          version == _sessionVersion &&
          !_signingIn &&
          !isSignedIn) {
        _savedTokens = tokens;
      }
    } on Exception {
      return;
    }
  }

  Future<PasswordSignInResult> unlockWithBiometrics({
    required String reason,
    required bool Function() isAttemptActive,
    required Future<bool> Function(DeviceSecurityStatus) confirmDeviceWarning,
    void Function(DeviceSecurityStatus)? onDeviceStatus,
  }) async {
    if (_disposed ||
        _signingIn ||
        _invalidating ||
        isSignedIn ||
        _savedTokens == null) {
      return PasswordSignInResult.cancelled;
    }
    _signingIn = true;
    final version = _sessionVersion;
    bool active() =>
        !_disposed && version == _sessionVersion && isAttemptActive();
    try {
      if (!await _deviceSecurity.canProceedWithSignIn(
            isAttemptActive: active,
            confirmWarning: confirmDeviceWarning,
            onStatus: onDeviceStatus,
          ) ||
          !active()) {
        return PasswordSignInResult.cancelled;
      }
      if (await _biometrics?.isAvailable() != true || !active()) {
        return PasswordSignInResult.cancelled;
      }
      if (await _biometrics?.authenticate(reason) != true || !active()) {
        return PasswordSignInResult.cancelled;
      }
      _tokens = _savedTokens;
      await _authRepository.getProfile();
      if (!active() || _tokens == null) return PasswordSignInResult.cancelled;
      _savedTokens = null;
      _unlocked = true;
      notifyListeners();
      return PasswordSignInResult.signedIn;
    } on RequestFailure catch (failure) {
      if (active() &&
          (failure.statusCode == 401 || failure.statusCode == 403)) {
        _savedTokens = null;
        _tokens = null;
        _unlocked = false;
        _sessionVersion++;
        await _writeStorage(_clearSavedSession);
      }
      return PasswordSignInResult.connectionFailed;
    } on Exception {
      return PasswordSignInResult.failed;
    } finally {
      if (!_unlocked) {
        if (active() && _tokens != null) _savedTokens = _tokens;
        _tokens = null;
      }
      _signingIn = false;
    }
  }

  TokenPair? _tokens;
  bool _signingIn = false;
  bool _disposed = false;
  bool _invalidating = false;
  Future<String?>? _refreshInFlight;
  Future<void> _storageWork = Future.value();
  int _sessionVersion = 0;

  bool get isSignedIn => _unlocked && _tokens != null;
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
        await _writeStorage(() => _tokenStorage.save(tokens));
      } finally {
        if (!_disposed && !isAttemptActive()) {
          await _writeStorage(_clearSavedSession);
        }
      }
      if (_disposed) return PasswordSignInResult.failed;
      if (!attemptIsActive()) return PasswordSignInResult.cancelled;
      await _writeStorage(() => _tokenStorage.blockRestoration(false));
      if (!attemptIsActive()) return PasswordSignInResult.cancelled;
      _tokens = tokens;
      _savedTokens = null;
      _unlocked = true;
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
    final version = _sessionVersion;
    bool isCurrentSession() =>
        !_disposed &&
        _sessionVersion == version &&
        identical(_tokens, previousTokens);
    try {
      final tokens = await _authRepository.refreshSession(
        previousTokens.refreshToken,
      );
      if (!isCurrentSession()) return null;
      await _writeStorage(() => _tokenStorage.save(tokens));
      if (!isCurrentSession()) return null;
      _tokens = tokens;
      notifyListeners();
      return tokens.accessToken;
    } on RequestFailure catch (failure, stackTrace) {
      if ((failure.statusCode == 401 || failure.statusCode == 403) &&
          isCurrentSession()) {
        _invalidating = true;
        _tokens = null;
        _savedTokens = null;
        _unlocked = false;
        _sessionVersion++;
        _refreshInFlight = null;
        notifyListeners();
        try {
          await _writeStorage(_clearSavedSession);
        } catch (_) {
          Error.throwWithStackTrace(failure, stackTrace);
        } finally {
          _invalidating = false;
        }
      }
      rethrow;
    } finally {
      if (_sessionVersion == version) _refreshInFlight = null;
    }
  }

  Future<void> _writeStorage(Future<void> Function() operation) {
    final result = _storageWork.then((_) => operation());
    _storageWork = result.catchError((Object _) {});
    return result;
  }

  Future<void> signOut() async {
    final tokens = _tokens;
    if (_disposed || tokens == null) return;
    _tokens = null;
    _savedTokens = null;
    _unlocked = false;
    _sessionVersion++;
    _refreshInFlight = null;
    _invalidating = true;
    notifyListeners();
    unawaited(_sendLogout(tokens));
    try {
      await _writeStorage(_clearSavedSession);
    } finally {
      _invalidating = false;
    }
  }

  Future<void> _clearSavedSession() async {
    try {
      await _tokenStorage.blockRestoration(true);
    } finally {
      await _tokenStorage.clear();
    }
  }

  Future<void> _sendLogout(TokenPair tokens) async {
    try {
      await _authRepository.signOut(tokens);
    } on Exception {
      return;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
