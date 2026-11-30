import 'package:flutter/foundation.dart';

import '../../../application/auth/services/biometric_sign_in_service.dart';

import '../../../application/auth/services/account_service.dart';
import '../../../application/auth/services/device_security_service.dart';
import '../../../core/models/device_security_status.dart';
import '../../../core/models/user_profile.dart';

class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel(
    this._accountService,
    this._deviceSecurity, [
    this._biometrics,
  ]);

  final BiometricSignInService? _biometrics;
  bool biometricEnabled = false;
  bool biometricAvailable = false;
  bool biometricBusy = false;
  bool biometricFailed = false;

  Future<void> setBiometrics(bool enabled) async {
    if (biometricBusy || _disposed) return;
    biometricBusy = true;
    biometricFailed = false;
    notifyListeners();
    try {
      await _biometrics?.setEnabled(enabled);
      if (!_disposed) biometricEnabled = enabled;
    } on Exception {
      if (!_disposed) biometricFailed = true;
    } finally {
      if (!_disposed) {
        biometricBusy = false;
        notifyListeners();
      }
    }
  }

  Future<void> _loadBiometrics() async {
    try {
      final enabled = await _biometrics?.isEnabled() ?? false;
      final available = await _biometrics?.isAvailable() ?? false;
      if (!_disposed) {
        biometricEnabled = enabled;
        biometricAvailable = available;
      }
    } on Exception {
      if (!_disposed) biometricFailed = true;
    }
  }

  final AccountService _accountService;
  final DeviceSecurityService _deviceSecurity;
  UserProfile? _profile;
  DeviceSecurityStatus? _deviceStatus;
  bool _loading = false;
  bool _failed = false;
  bool _disposed = false;

  UserProfile? get profile => _profile;
  DeviceSecurityStatus? get deviceStatus => _deviceStatus;
  bool get isLoading => _loading;
  bool get hasFailed => _failed;

  Future<void> load() async {
    if (_loading || _disposed) return;
    _loading = true;
    _failed = false;
    notifyListeners();
    await Future.wait([_loadProfile(), _loadDeviceStatus(), _loadBiometrics()]);
    if (_disposed) return;
    _loading = false;
    notifyListeners();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await _accountService.getProfile();
      if (!_disposed) _profile = profile;
    } on Exception {
      if (!_disposed) _failed = true;
    }
  }

  Future<void> _loadDeviceStatus() async {
    try {
      final status = await _deviceSecurity.checkStatus();
      if (!_disposed) _deviceStatus = status;
    } on Exception {
      if (!_disposed) _deviceStatus = DeviceSecurityStatus.unavailable;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
