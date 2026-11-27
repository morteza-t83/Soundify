import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../application/appearance/stores/appearance_store.dart';
import '../../appearance/widgets/language_selector.dart';
import '../../l10n/app_localizations.dart';
import '../widgets/slide_progress.dart';
import '../widgets/welcome_slide.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, required this.onComplete});

  final Future<void> Function() onComplete;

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
  bool _saving = false;
  bool _saveFailed = false;

  bool get _hasNextSlide => _index + 1 < _slides.length;

  Future<void> _continue() async {
    if (_saving) return;
    if (_hasNextSlide) {
      setState(() {
        _index++;
        _saveFailed = false;
      });
      return;
    }
    await _complete();
  }

  Future<void> _complete() async {
    if (_saving || context.read<AppearanceStore>().isSavingLanguage) return;
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    try {
      await widget.onComplete();
    } catch (_) {
      if (mounted) setState(() => _saveFailed = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final isSavingLanguage = context.select(
      (AppearanceStore store) => store.isSavingLanguage,
    );
    final canComplete = !_saving && !isSavingLanguage;
    final canAdvance = !_saving && (_hasNextSlide || !isSavingLanguage);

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
                        LanguageSelector(enabled: !_saving),
                        const Spacer(),
                        TextButton(
                          onPressed: canComplete ? _complete : null,
                          child: Text(localizations.skip),
                        ),
                      ],
                    ),
                    const Spacer(),
                    _slides[_index](localizations),
                    const Spacer(),
                    SlideProgress(count: _slides.length, activeIndex: _index),
                    const SizedBox(height: 24),
                    if (_saveFailed)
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
                        onPressed: canAdvance ? _continue : null,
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
