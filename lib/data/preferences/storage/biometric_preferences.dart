import 'package:shared_preferences/shared_preferences.dart';

class BiometricPreferences {
  Future<bool> isEnabled() async =>
      (await SharedPreferences.getInstance()).getBool('auth.biometrics') ??
      false;

  Future<void> setEnabled(bool enabled) async {
    if (!await (await SharedPreferences.getInstance()).setBool(
      'auth.biometrics',
      enabled,
    )) {
      throw Exception('Could not save biometric preference');
    }
  }
}
