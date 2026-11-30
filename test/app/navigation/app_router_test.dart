import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:soundify/app/navigation/app_router.dart';
import 'package:soundify/application/appearance/stores/appearance_store.dart';
import 'package:soundify/application/onboarding/services/onboarding_service.dart';
import 'package:soundify/data/preferences/storage/appearance_preferences.dart';
import 'package:soundify/data/preferences/storage/onboarding_preferences.dart';

void main() {
  test('the Home route checks the current session on each request', () {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final appearance = AppearanceStore(AppearancePreferences(), const [
      Locale('en'),
    ]);
    addTearDown(appearance.dispose);
    var signedIn = false;
    final router = AppRouter(
      appearanceStore: appearance,
      onboardingService: OnboardingService(OnboardingPreferences()),
      isSignedIn: () => signedIn,
      readFavoritesStore: () => throw UnimplementedError(),
      readCatalogService: () => throw UnimplementedError(),
      readPlaybackStore: () => throw UnimplementedError(),
    );
    const home = RouteSettings(name: '/home');

    expect(router.generateRoute(home)?.settings.name, '/sign-in');
    expect(
      router
          .generateRoute(const RouteSettings(name: '/profile'))
          ?.settings
          .name,
      '/sign-in',
    );

    signedIn = true;
    expect(router.generateRoute(home)?.settings.name, '/home');
    expect(
      router
          .generateRoute(const RouteSettings(name: '/profile'))
          ?.settings
          .name,
      '/profile',
    );
    expect(
      router
          .generateRoute(const RouteSettings(name: '/registration'))
          ?.settings
          .name,
      '/registration',
    );
    expect(
      router
          .generateRoute(const RouteSettings(name: '/email-verification'))
          ?.settings
          .name,
      '/sign-in',
    );
    final verification = router.generateRoute(
      const RouteSettings(
        name: '/email-verification',
        arguments: EmailVerificationArguments('listener@example.com'),
      ),
    );
    expect(verification?.settings.name, '/email-verification');
    expect(
      (verification?.settings.arguments as EmailVerificationArguments)
          .resendDelay,
      Duration.zero,
    );
  });
}
