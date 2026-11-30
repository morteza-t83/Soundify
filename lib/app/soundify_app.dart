import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
  late final _router = AppRouter(
    appearanceStore: widget.dependencies.appearanceStore,
    onboardingService: widget.dependencies.onboardingService,
    isSignedIn: () => widget.dependencies.sessionStore.isSignedIn,
  );

  @override
  void dispose() {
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
      ],
      child: Selector<AppearanceStore, Locale?>(
        selector: (_, store) => store.locale,
        builder: (context, locale, _) => MaterialApp(
          title: 'Soundify',
          debugShowCheckedModeBanner: false,
          locale: locale,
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
          onGenerateInitialRoutes: _router.initialRoutes,
          onGenerateRoute: _router.generateRoute,
        ),
      ),
    );
  }
}
