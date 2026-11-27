import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';

import '../../../data/preferences/storage/appearance_preferences.dart';

class AppearanceStore extends ChangeNotifier {
  AppearanceStore(this._preferences, this._supportedLocales);

  final AppearancePreferences _preferences;
  final List<Locale> _supportedLocales;
  Locale? _locale;

  Locale? get locale => _locale;

  Future<void> load() async {
    final languageCode = await _preferences.readLanguageCode();
    if (languageCode == null) return;
    final locale = Locale(languageCode);
    if (!_supportedLocales.contains(locale)) return;
    _locale = locale;
    notifyListeners();
  }

  Future<void> setLanguage(Locale locale) async {
    if (!_supportedLocales.contains(locale) || locale == _locale) return;
    _locale = locale;
    notifyListeners();
    await _preferences.saveLanguageCode(locale.languageCode);
  }
}
