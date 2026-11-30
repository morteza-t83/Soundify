import 'dart:async';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';
import 'package:soundify/core/models/appearance_theme.dart';
import 'package:soundify/application/appearance/stores/appearance_store.dart';
import 'package:soundify/data/preferences/storage/appearance_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const supportedLocales = [Locale('en'), Locale('fa')];
  const languageKey = 'appearance_language_code';

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  AppearanceStore createStore() {
    final store = AppearanceStore(AppearancePreferences(), supportedLocales);
    addTearDown(store.dispose);
    return store;
  }

  test(
    'theme follows the device by default and ignores unknown saved values',
    () async {
      final store = createStore();
      expect(store.theme, AppearanceTheme.system);
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({
            'appearance_theme': 'unknown',
          });
      await store.load();
      expect(store.theme, AppearanceTheme.system);
    },
  );

  test('each theme choice survives a new store', () async {
    final store = createStore();
    for (final theme in [
      AppearanceTheme.dark,
      AppearanceTheme.light,
      AppearanceTheme.system,
    ]) {
      await store.setTheme(theme);
      final restarted = createStore();
      await restarted.load();
      expect(restarted.theme, theme);
    }
  });

  test('theme applies immediately and rolls back a failed save', () async {
    final backend = _ControlledPreferences();
    SharedPreferencesAsyncPlatform.instance = backend;
    final store = createStore();
    final save = store.setTheme(AppearanceTheme.dark);
    expect(store.theme, AppearanceTheme.dark);
    expect(store.isSavingTheme, isTrue);
    await store.setTheme(AppearanceTheme.light);
    expect(store.theme, AppearanceTheme.dark);
    final failure = expectLater(save, throwsStateError);
    backend.write.completeError(StateError('Write rejected'));
    await failure;
    expect(store.theme, AppearanceTheme.system);
    expect(store.isSavingTheme, isFalse);
  });

  test('a saved language is published and loaded by a new store', () async {
    final store = createStore();
    await store.setLanguage(const Locale('fa'));

    expect(store.locale, const Locale('fa'));

    final restartedStore = createStore();
    await restartedStore.load();
    expect(restartedStore.locale, const Locale('fa'));
  });

  test(
    'an unsupported saved language leaves device locale resolution enabled',
    () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({languageKey: 'fr'});
      final store = createStore();

      await store.load();

      expect(store.locale, isNull);
    },
  );

  test('a failed language write preserves the previous locale', () async {
    final backend = _ControlledPreferences();
    SharedPreferencesAsyncPlatform.instance = backend;
    final store = createStore();
    final load = store.load();
    backend.read.complete('en');
    await load;

    final save = store.setLanguage(const Locale('fa'));
    expect(store.isSavingLanguage, isTrue);
    expect(store.locale, const Locale('en'));
    final failure = expectLater(save, throwsStateError);
    backend.write.completeError(StateError('Write rejected'));
    await failure;

    expect(store.locale, const Locale('en'));
    expect(store.isSavingLanguage, isFalse);
  });

  test('a failed load reports the error to the startup caller', () async {
    final backend = _ControlledPreferences();
    SharedPreferencesAsyncPlatform.instance = backend;
    final store = createStore();

    final load = store.load();
    final failure = expectLater(load, throwsStateError);
    backend.read.completeError(StateError('Read rejected'));
    await failure;

    expect(store.locale, isNull);
  });

  test('a late language read does not update a disposed store', () async {
    final backend = _ControlledPreferences();
    SharedPreferencesAsyncPlatform.instance = backend;
    final store = AppearanceStore(AppearancePreferences(), supportedLocales);

    final load = store.load();
    store.dispose();
    backend.read.complete('fa');
    await load;

    expect(store.locale, isNull);
  });
}

final class _ControlledPreferences extends InMemorySharedPreferencesAsync {
  _ControlledPreferences() : super.empty();

  final read = Completer<String?>();
  final write = Completer<bool>();

  @override
  Future<String?> getString(String key, SharedPreferencesOptions options) =>
      read.future;

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) => write.future;
}
