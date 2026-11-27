import 'package:shared_preferences/shared_preferences.dart';

class AppearancePreferences {
  static const _languageCodeKey = 'appearance_language_code';

  final _preferences = SharedPreferencesAsync();

  Future<String?> readLanguageCode() async {
    final savedCode = await _preferences.getString(_languageCodeKey);
    if (savedCode != null) return savedCode;

    final legacyPreferences = await SharedPreferences.getInstance();
    final legacyCode = legacyPreferences.get(_languageCodeKey);
    if (legacyCode is! String) return null;

    try {
      await saveLanguageCode(legacyCode);
    } catch (_) {
      return legacyCode;
    }
    return legacyCode;
  }

  Future<void> saveLanguageCode(String languageCode) =>
      _preferences.setString(_languageCodeKey, languageCode);
}
