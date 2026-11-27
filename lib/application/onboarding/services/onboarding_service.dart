import '../../../data/preferences/storage/onboarding_preferences.dart';

class OnboardingService {
  OnboardingService(this._preferences);

  final OnboardingPreferences _preferences;

  Future<bool> isComplete() => _preferences.isComplete();

  Future<void> complete() => _preferences.markComplete();
}
