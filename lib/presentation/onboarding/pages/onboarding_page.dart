import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../appearance/widgets/language_selector.dart';
import '../../l10n/app_localizations.dart';
import '../view_models/onboarding_view_model.dart';
import '../widgets/slide_progress.dart';
import '../widgets/welcome_slide.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  static final _slides = <WelcomeSlide Function(AppLocalizations)>[
    (strings) => WelcomeSlide(
      icon: Icons.headphones,
      title: strings.welcomeTitleOne,
      description: strings.welcomeDescriptionOne,
    ),
    (strings) => WelcomeSlide(
      icon: Icons.favorite,
      title: strings.welcomeTitleTwo,
      description: strings.welcomeDescriptionTwo,
    ),
    (strings) => WelcomeSlide(
      icon: Icons.play_circle_fill,
      title: strings.welcomeTitleThree,
      description: strings.welcomeDescriptionThree,
    ),
  ];

  int _index = 0;

  bool get _hasNextSlide => _index + 1 < _slides.length;

  void _nextSlide() {
    final viewModel = context.read<OnboardingViewModel>();
    if (viewModel.isSaving || !_hasNextSlide) return;
    setState(() => _index++);
    viewModel.clearSaveError();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final viewModel = context.watch<OnboardingViewModel>();
    final complete = viewModel.canComplete ? viewModel.complete : null;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  children: [
                    Row(
                      children: [
                        LanguageSelector(enabled: !viewModel.isSaving),
                        const Spacer(),
                        TextButton(
                          onPressed: complete,
                          child: Text(localizations.skip),
                        ),
                      ],
                    ),
                    const Spacer(),
                    _slides[_index](localizations),
                    const Spacer(),
                    SlideProgress(count: _slides.length, activeIndex: _index),
                    const SizedBox(height: 24),
                    if (viewModel.saveFailed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            localizations.onboardingSaveError,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _hasNextSlide
                            ? (viewModel.isSaving ? null : _nextSlide)
                            : complete,
                        child: Text(
                          _hasNextSlide
                              ? localizations.next
                              : localizations.getStarted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
