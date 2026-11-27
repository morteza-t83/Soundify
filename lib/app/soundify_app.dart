import 'package:flutter/material.dart';

import '../presentation/appearance/widgets/language_selector.dart';
import '../presentation/l10n/app_localizations.dart';
import '../presentation/onboarding/pages/onboarding_page.dart';
import '../presentation/onboarding/pages/splash_page.dart';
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
    _onboardingComplete = widget.dependencies.onboardingService.isComplete();
    widget.dependencies.appearanceStore.load();
  }

  Future<void> _completeOnboarding() async {
    await widget.dependencies.onboardingService.complete();
    if (mounted) setState(() => _onboardingComplete = Future.value(true));
  }

  @override
  void dispose() {
    widget.dependencies.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appearanceStore = widget.dependencies.appearanceStore;
    return ListenableBuilder(
      listenable: appearanceStore,
      builder: (context, _) => MaterialApp(
        title: 'Soundify',
        locale: appearanceStore.locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        ),
        home: FutureBuilder<bool>(
          future: _onboardingComplete,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const SplashPage();
            }
            if (snapshot.hasError) {
              final localizations = AppLocalizations.of(context)!;
              return Scaffold(
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(localizations.startupPreferencesError),
                      TextButton(
                        onPressed: () => setState(
                          () => _onboardingComplete = widget
                              .dependencies
                              .onboardingService
                              .isComplete(),
                        ),
                        child: Text(localizations.retry),
                      ),
                    ],
                  ),
                ),
              );
            }
            if (snapshot.data != true) {
              return OnboardingPage(
                onComplete: _completeOnboarding,
                appearanceStore: appearanceStore,
              );
            }
            return Scaffold(
              body: SafeArea(
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.topLeft,
                      child: LanguageSelector(appearanceStore: appearanceStore),
                    ),
                    const Spacer(),
                    const Center(child: Text('Soundify')),
                    const Spacer(),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
