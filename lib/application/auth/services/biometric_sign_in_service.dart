import '../../../data/auth/adapters/biometric_authenticator.dart';
import '../../../data/preferences/storage/biometric_preferences.dart';

class BiometricSignInService {
  BiometricSignInService(this._authenticator, this._preferences);
  final BiometricAuthenticator _authenticator;
  final BiometricPreferences _preferences;

  Future<bool> isAvailable() => _authenticator.isAvailable();
  Future<bool> isEnabled() => _preferences.isEnabled();
  Future<void> setEnabled(bool enabled) async {
    if (enabled && !await isAvailable()) {
      throw Exception('Biometrics unavailable');
    }
    await _preferences.setEnabled(enabled);
  }

  Future<bool> authenticate(String reason) =>
      _authenticator.authenticate(reason);
}
