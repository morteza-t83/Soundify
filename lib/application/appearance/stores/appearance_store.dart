import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';

import '../../../core/models/appearance_theme.dart';
import '../../../data/preferences/storage/appearance_preferences.dart';

class AppearanceStore extends ChangeNotifier {
  AppearanceStore(this._preferences, this._supportedLocales);

  final AppearancePreferences _preferences;
  final List<Locale> _supportedLocales;
  Locale? _locale;
  AppearanceTheme _theme = AppearanceTheme.system;
  bool _isSavingTheme = false;

  AppearanceTheme get theme => _theme;
  bool get isSavingTheme => _isSavingTheme;
  bool _isSavingLanguage = false;
  bool _disposed = false;

  Locale? get locale => _locale;
  bool get isSavingLanguage => _isSavingLanguage;

  Future<void> load() async {
    final languageCode = await _preferences.readLanguageCode();
    final savedTheme = await _preferences.readTheme();
    if (_disposed) return;
    _theme = AppearanceTheme.values.firstWhere(
      (theme) => theme.name == savedTheme,
      orElse: () => AppearanceTheme.system,
    );
    notifyListeners();
    if (languageCode == null) return;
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

  Future<void> setTheme(AppearanceTheme theme) async {
    if (_disposed || _isSavingTheme || theme == _theme) return;
    final previous = _theme;
    _theme = theme;
    _isSavingTheme = true;
    notifyListeners();
    try {
      await _preferences.saveTheme(theme.name);
    } catch (_) {
      if (!_disposed) _theme = previous;
      rethrow;
    } finally {
      _isSavingTheme = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
