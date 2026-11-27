import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../application/appearance/stores/appearance_store.dart';
import '../presentation/l10n/app_localizations.dart';
import '../presentation/onboarding/pages/onboarding_page.dart';
import '../presentation/onboarding/pages/splash_page.dart';
import '../presentation/onboarding/view_models/onboarding_view_model.dart';
import 'app_dependencies.dart';

class SoundifyApp extends StatefulWidget {
  const SoundifyApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<SoundifyApp> createState() => _SoundifyAppState();
}

class _SoundifyAppState extends State<SoundifyApp> {
  late Future<bool> _onboardingComplete;

  @override
  void initState() {
    super.initState();
    _onboardingComplete = _loadStartupPreferences();
  }

  Future<bool> _loadStartupPreferences() async {
    final dependencies = widget.dependencies;
    await dependencies.appearanceStore.load();
    return dependencies.onboardingService.isComplete();
  }

  Future<void> _completeOnboarding() async {
    await widget.dependencies.onboardingService.complete();
    if (mounted) {
      setState(() {
        _onboardingComplete = SynchronousFuture(true);
      });
    }
  }

  @override
  void dispose() {
    widget.dependencies.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: widget.dependencies.appearanceStore,
      child: Selector<AppearanceStore, Locale?>(
        selector: (_, store) => store.locale,
        builder: (context, locale, home) => MaterialApp(
          title: 'Soundify',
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
          home: home,
        ),
        child: FutureBuilder<bool>(
          future: _onboardingComplete,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const SplashPage();
            }
            if (snapshot.hasError) {
              return SplashPage(
                onRetry: () {
                  setState(() {
                    _onboardingComplete = _loadStartupPreferences();
                  });
                },
              );
            }
            if (snapshot.data != true) {
              return ChangeNotifierProvider(
                create: (_) => OnboardingViewModel(
                  widget.dependencies.appearanceStore,
                  _completeOnboarding,
                ),
                child: const OnboardingPage(),
              );
            }
            return const Scaffold(body: Center(child: Text('Soundify')));
          },
        ),
      ),
    );
  }
}
