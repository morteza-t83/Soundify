import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';

import '../../../data/preferences/storage/appearance_preferences.dart';

class AppearanceStore extends ChangeNotifier {
  AppearanceStore(this._preferences, this._supportedLocales);

  final AppearancePreferences _preferences;
  final List<Locale> _supportedLocales;
  Locale? _locale;
  bool _isSavingLanguage = false;
  bool _disposed = false;

  Locale? get locale => _locale;
  bool get isSavingLanguage => _isSavingLanguage;

  Future<void> load() async {
    final String? languageCode;
    try {
      languageCode = await _preferences.readLanguageCode();
    } catch (_) {
      return;
    }
    if (_disposed || languageCode == null) return;
    final locale = Locale(languageCode);
    if (!_supportedLocales.contains(locale) || locale == _locale) return;
    _locale = locale;
    notifyListeners();
  }

  Future<void> setLanguage(Locale locale) async {
    if (_disposed ||
        _isSavingLanguage ||
        !_supportedLocales.contains(locale) ||
        locale == _locale) {
      return;
    }
    _isSavingLanguage = true;
    notifyListeners();
    try {
      await _preferences.saveLanguageCode(locale.languageCode);
      if (!_disposed) _locale = locale;
    } finally {
      _isSavingLanguage = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
