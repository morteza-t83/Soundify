import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/models/appearance_theme.dart';
import '../application/appearance/stores/appearance_store.dart';
import '../presentation/l10n/app_localizations.dart';
import 'app_dependencies.dart';
import 'navigation/app_router.dart';

class SoundifyApp extends StatefulWidget {
  const SoundifyApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<SoundifyApp> createState() => _SoundifyAppState();
}

class _SoundifyAppState extends State<SoundifyApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late bool _wasSignedIn;
  late final _router = AppRouter(
    appearanceStore: widget.dependencies.appearanceStore,
    onboardingService: widget.dependencies.onboardingService,
    isSignedIn: () => widget.dependencies.sessionStore.isSignedIn,
    readFavoritesStore: () => widget.dependencies.favoritesStore,
    readCatalogService: () => widget.dependencies.catalogService,
    readPlaybackStore: () => widget.dependencies.playbackStore,
  );

  @override
  void initState() {
    super.initState();
    _wasSignedIn = widget.dependencies.sessionStore.isSignedIn;
    widget.dependencies.sessionStore.addListener(_sessionChanged);
  }

  void _sessionChanged() {
    final signedIn = widget.dependencies.sessionStore.isSignedIn;
    if (_wasSignedIn && !signedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !widget.dependencies.sessionStore.isSignedIn) {
          _navigatorKey.currentState?.pushNamedAndRemoveUntil(
            '/sign-in',
            (_) => false,
          );
        }
      });
    }
    _wasSignedIn = signedIn;
  }

  @override
  void dispose() {
    widget.dependencies.sessionStore.removeListener(_sessionChanged);
    widget.dependencies.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dependencies = widget.dependencies;
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: dependencies.appearanceStore),
        ChangeNotifierProvider.value(value: dependencies.sessionStore),
        Provider.value(value: dependencies.deviceSecurityService),
        Provider.value(value: dependencies.accountService),
        Provider.value(value: dependencies.playlistService),
        Provider.value(value: dependencies.biometricSignInService),
      ],
      child: Consumer<AppearanceStore>(
        builder: (context, appearance, _) => MaterialApp(
          navigatorKey: _navigatorKey,
          title: 'Soundify',
          debugShowCheckedModeBanner: false,
          locale: appearance.locale,
          localeResolutionCallback: (deviceLocale, supportedLocales) {
            return supportedLocales.firstWhere(
              (supported) =>
                  supported.languageCode == deviceLocale?.languageCode,
              orElse: () => const Locale('en'),
            );
          },
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.deepPurple,
              brightness: Brightness.dark,
            ),
          ),
          themeMode: switch (appearance.theme) {
            AppearanceTheme.system => ThemeMode.system,
            AppearanceTheme.light => ThemeMode.light,
            AppearanceTheme.dark => ThemeMode.dark,
          },
          onGenerateInitialRoutes: _router.initialRoutes,
          onGenerateRoute: _router.generateRoute,
        ),
      ),
    );
  }
}
