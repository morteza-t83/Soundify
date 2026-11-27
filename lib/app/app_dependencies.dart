import '../application/appearance/stores/appearance_store.dart';
import '../application/onboarding/services/onboarding_service.dart';
import '../core/network/dio_client.dart';
import '../data/preferences/storage/appearance_preferences.dart';
import '../data/preferences/storage/onboarding_preferences.dart';
import '../presentation/l10n/app_localizations.dart';

const soundifyApiBaseUrl = String.fromEnvironment(
  'SOUNDIFY_API_BASE_URL',
  defaultValue: 'https://soundify.easyfound.ir/api/v1',
);

class AppDependencies {
  AppDependencies({required String? Function() readAccessToken})
    : apiClient = DioClient(
        baseUrl: soundifyApiBaseUrl,
        readAccessToken: readAccessToken,
      );

  final onboardingService = OnboardingService(OnboardingPreferences());
  final appearanceStore = AppearanceStore(
    AppearancePreferences(),
    AppLocalizations.supportedLocales,
  );
  final DioClient apiClient;

  void dispose() {
    appearanceStore.dispose();
    apiClient.close();
  }
}
