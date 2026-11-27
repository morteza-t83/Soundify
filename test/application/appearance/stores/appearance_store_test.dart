import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:soundify/application/appearance/stores/appearance_store.dart';
import 'package:soundify/data/preferences/storage/appearance_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const supportedLocales = [Locale('en'), Locale('fa')];

  test(
    'language changes immediately and persists for the next store',
    () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = AppearancePreferences();
      final store = AppearanceStore(preferences, supportedLocales);

      await store.setLanguage(const Locale('fa'));

      expect(store.locale, const Locale('fa'));

      final restartedStore = AppearanceStore(preferences, supportedLocales);
      await restartedStore.load();

      expect(restartedStore.locale, const Locale('fa'));
    },
  );

  test(
    'unsupported saved languages leave device locale resolution enabled',
    () async {
      SharedPreferences.setMockInitialValues({
        'appearance_language_code': 'fr',
      });
      final store = AppearanceStore(AppearancePreferences(), supportedLocales);

      await store.load();

      expect(store.locale, isNull);
    },
  );
}
