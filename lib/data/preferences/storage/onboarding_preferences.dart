import 'package:shared_preferences/shared_preferences.dart';

class OnboardingPreferences {
  static const _completedKey = 'onboarding_completed';

  Future<bool> isComplete() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.reload();
    return preferences.getBool(_completedKey) ?? false;
  }

  Future<void> markComplete() async {
    final preferences = await SharedPreferences.getInstance();
    if (!await preferences.setBool(_completedKey, true)) {
      throw StateError('Could not save onboarding completion');
    }
  }
}
