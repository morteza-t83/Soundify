import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:soundify/application/onboarding/services/onboarding_service.dart';
import 'package:soundify/data/preferences/storage/onboarding_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('onboarding is incomplete by default and completion persists', () async {
    final service = OnboardingService(OnboardingPreferences());

    expect(await service.isComplete(), isFalse);

    await service.complete();

    final preferences = await SharedPreferences.getInstance();
    await preferences.reload();
    final restartedService = OnboardingService(OnboardingPreferences());
    expect(await restartedService.isComplete(), isTrue);
  });

  test(
    'a rejected write reports failure and allows completion to retry',
    () async {
      final backend = _RejectingPreferences();
      SharedPreferencesStorePlatform.instance = backend;
      final service = OnboardingService(OnboardingPreferences());

      await expectLater(service.complete(), throwsStateError);
      final preferences = await SharedPreferences.getInstance();
      await preferences.reload();
      expect(await service.isComplete(), isFalse);

      backend.rejectWrites = false;
      await service.complete();
      await preferences.reload();
      expect(await service.isComplete(), isTrue);
    },
  );
}

class _RejectingPreferences extends InMemorySharedPreferencesStore {
  _RejectingPreferences() : super.empty();

  bool rejectWrites = true;

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    if (rejectWrites) return false;
    return super.setValue(valueType, key, value);
  }
}
