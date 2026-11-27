import 'package:flutter/material.dart';

import '../../../application/appearance/stores/appearance_store.dart';
import '../../appearance/widgets/language_selector.dart';
import '../../l10n/app_localizations.dart';
import '../widgets/slide_progress.dart';
import '../widgets/welcome_slide.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({
    super.key,
    required this.onComplete,
    required this.appearanceStore,
  });

  final Future<void> Function() onComplete;
  final AppearanceStore appearanceStore;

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

  bool get _hasNextSlide => _index + 1 < _slides.length;

  Future<void> _continue() async {
    if (_saving) return;
    if (_hasNextSlide) {
      setState(() => _index++);
      return;
    }
    await _complete();
  }

  Future<void> _complete() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await widget.onComplete();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              Row(
                textDirection: TextDirection.ltr,
                children: [
                  LanguageSelector(appearanceStore: widget.appearanceStore),
                  const Spacer(),
                  TextButton(
                    onPressed: _saving ? null : _complete,
                    child: Text(localizations.skip),
                  ),
                ],
              ),
              const Spacer(),
              _slides[_index](localizations),
              const Spacer(),
              SlideProgress(count: _slides.length, activeIndex: _index),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _continue,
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
    );
  }
}
