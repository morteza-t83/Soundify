import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:soundify/application/onboarding/services/onboarding_service.dart';
import 'package:soundify/data/preferences/storage/onboarding_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('onboarding is incomplete by default and completion persists', () async {
    SharedPreferences.setMockInitialValues({});
    final service = OnboardingService(OnboardingPreferences());

    expect(await service.isComplete(), isFalse);

    await service.complete();

    expect(await service.isComplete(), isTrue);
  });
}
