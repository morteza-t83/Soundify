import '../application/playback/stores/playback_store.dart';
import '../data/playback/adapters/just_audio_playback_engine.dart';
import '../application/library/stores/favorites_store.dart';
import '../data/library/repositories/api_favorites_repository.dart';
import '../application/library/services/playlist_service.dart';
import '../data/library/repositories/api_playlist_repository.dart';
import '../application/catalog/services/catalog_service.dart';
import '../data/catalog/repositories/api_catalog_repository.dart';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../application/auth/services/biometric_sign_in_service.dart';
import '../data/auth/adapters/local_auth_biometric_authenticator.dart';
import '../data/preferences/storage/biometric_preferences.dart';

import '../application/appearance/stores/appearance_store.dart';
import '../application/auth/services/device_security_service.dart';
import '../application/auth/services/account_service.dart';
import '../application/auth/stores/session_store.dart';
import '../application/onboarding/services/onboarding_service.dart';
import '../core/network/dio_client.dart';
import '../data/auth/adapters/android_device_security_checker.dart';
import '../data/auth/repositories/api_auth_repository.dart';
import '../data/auth/storage/secure_token_storage.dart';
import '../data/preferences/storage/appearance_preferences.dart';
import '../data/preferences/storage/onboarding_preferences.dart';
import '../presentation/l10n/app_localizations.dart';

const soundifyApiBaseUrl = String.fromEnvironment(
  'SOUNDIFY_API_BASE_URL',
  defaultValue: 'https://soundify.easyfound.ir/api/v1',
);

class AppDependencies {
  AppDependencies() {
    _apiClient = DioClient(
      baseUrl: soundifyApiBaseUrl,
      readAccessToken: () => sessionStore.accessToken,
      refreshAccessToken: (token) => sessionStore.refreshAccessToken(token),
      readSessionVersion: () => sessionStore.sessionVersion,
    );
    final authRepository = ApiAuthRepository(_apiClient);
    accountService = AccountService(authRepository);
    playlistService = PlaylistService(ApiPlaylistRepository(_apiClient));
    sessionStore = SessionStore(
      authRepository,
      const SecureTokenStorage(FlutterSecureStorage()),
      deviceSecurityService,
      biometrics: biometricSignInService,
    );
    sessionStore.addListener(_sessionChanged);
  }

  final biometricSignInService = BiometricSignInService(
    LocalAuthBiometricAuthenticator(),
    BiometricPreferences(),
  );
  final onboardingService = OnboardingService(OnboardingPreferences());
  final deviceSecurityService = const DeviceSecurityService(
    AndroidDeviceSecurityChecker(),
  );
  final appearanceStore = AppearanceStore(
    AppearancePreferences(),
    AppLocalizations.supportedLocales,
  );
  late final SessionStore sessionStore;
  late final AccountService accountService;
  late final PlaylistService playlistService;
  PlaybackStore? _playbackStore;
  PlaybackStore get playbackStore {
    if (!sessionStore.isSignedIn) throw StateError('No signed-in session');
    return _playbackStore ??= PlaybackStore(JustAudioPlaybackEngine());
  }

  FavoritesStore? _favoritesStore;
  CatalogService? _catalogService;
  FavoritesStore get favoritesStore {
    if (!sessionStore.isSignedIn) throw StateError('No signed-in session');
    return _favoritesStore ??= FavoritesStore(
      ApiFavoritesRepository(_apiClient),
    );
  }

  CatalogService get catalogService => _catalogService ??= CatalogService(
    ApiCatalogRepository(_apiClient),
    favorites: favoritesStore,
  );
  void _sessionChanged() {
    if (!sessionStore.isSignedIn) {
      _playbackStore?.clear();
      _playbackStore?.dispose();
      _playbackStore = null;
      _favoritesStore?.clear();
      _favoritesStore?.dispose();
      _favoritesStore = null;
      _catalogService = null;
    }
  }

  late final DioClient _apiClient;

  void dispose() {
    sessionStore.removeListener(_sessionChanged);
    _favoritesStore?.dispose();
    _playbackStore?.dispose();
    appearanceStore.dispose();
    sessionStore.dispose();
    _apiClient.close();
  }
}
