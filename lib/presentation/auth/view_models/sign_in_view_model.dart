import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../application/auth/services/device_security_service.dart';
import '../../../application/auth/stores/session_store.dart';
import '../../../core/models/device_security_status.dart';

class SignInViewModel extends ChangeNotifier {
  SignInViewModel(this._sessionStore, this._deviceSecurity) {
    unawaited(_loadDeviceStatus());
  }

  final SessionStore _sessionStore;
  final DeviceSecurityService _deviceSecurity;
  DeviceSecurityStatus? _deviceStatus;
  PasswordSignInResult? _failure;
  bool _isSubmitting = false;
  bool _hasSubmitted = false;
  bool _disposed = false;
  String? _verificationEmail;

  DeviceSecurityStatus? get deviceStatus => _deviceStatus;
  PasswordSignInResult? get failure => _failure;
  bool get isSubmitting => _isSubmitting;
  String? get verificationEmail => _verificationEmail;

  Future<void> _loadDeviceStatus() async {
    final status = await _deviceSecurity.checkStatus();
    if (!_hasSubmitted) _updateDeviceStatus(status);
  }

  void _updateDeviceStatus(DeviceSecurityStatus status) {
    if (_disposed || _deviceStatus == status) return;
    _deviceStatus = status;
    notifyListeners();
  }

  void clearFailure() {
    if (_failure == null) return;
    _failure = null;
    _verificationEmail = null;
    notifyListeners();
  }

  bool get canRetryBiometrics => _sessionStore.canRetryBiometrics;

  Future<bool> unlockWithBiometrics(
    String reason,
    Future<bool> Function(DeviceSecurityStatus) confirmDeviceWarning,
  ) async {
    if (_disposed || _isSubmitting) return false;
    _hasSubmitted = true;
    _isSubmitting = true;
    _failure = null;
    notifyListeners();
    final result = await _sessionStore.unlockWithBiometrics(
      reason: reason,
      isAttemptActive: () => !_disposed,
      confirmDeviceWarning: confirmDeviceWarning,
      onDeviceStatus: _updateDeviceStatus,
    );
    if (_disposed) return false;
    _isSubmitting = false;
    if (result != PasswordSignInResult.cancelled &&
        result != PasswordSignInResult.signedIn) {
      _failure = result;
    }
    notifyListeners();
    return result == PasswordSignInResult.signedIn;
  }

  Future<bool> signIn({
    required String email,
    required String password,
    required Future<bool> Function(DeviceSecurityStatus) confirmDeviceWarning,
  }) async {
    if (_disposed || _isSubmitting) return false;
    _hasSubmitted = true;
    _isSubmitting = true;
    _failure = null;
    _verificationEmail = null;
    notifyListeners();

    final result = await _sessionStore.signIn(
      email: email,
      password: password,
      isAttemptActive: () => !_disposed,
      confirmDeviceWarning: confirmDeviceWarning,
      onDeviceStatus: _updateDeviceStatus,
    );
    if (_disposed) return false;
    if (result == PasswordSignInResult.signedIn) return true;

    _isSubmitting = false;
    if (result == PasswordSignInResult.accountNotVerified) {
      _verificationEmail = email;
    }
    if (result != PasswordSignInResult.cancelled) _failure = result;
    notifyListeners();
    return false;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
