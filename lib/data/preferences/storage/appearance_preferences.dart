import 'package:shared_preferences/shared_preferences.dart';

class AppearancePreferences {
  static const _themeKey = 'appearance_theme';

  Future<String?> readTheme() => _preferences.getString(_themeKey);

  Future<void> saveTheme(String theme) =>
      _preferences.setString(_themeKey, theme);

  static const _languageCodeKey = 'appearance_language_code';

  final _preferences = SharedPreferencesAsync();

  Future<String?> readLanguageCode() =>
      _preferences.getString(_languageCodeKey);

  Future<void> saveLanguageCode(String languageCode) =>
      _preferences.setString(_languageCodeKey, languageCode);
}
