import 'package:flutter/material.dart';

import '../../../application/appearance/stores/appearance_store.dart';
import '../../appearance/widgets/language_selector.dart';
import '../../l10n/app_localizations.dart';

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
  int _index = 0;
  bool _saving = false;

  Future<void> _continue(int slideCount) async {
    if (_saving) return;
    if (_index < slideCount - 1) {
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
    final colors = Theme.of(context).colorScheme;
    final slides = [
      (
        icon: Icons.headphones,
        title: localizations.welcomeTitleOne,
        description: localizations.welcomeDescriptionOne,
      ),
      (
        icon: Icons.favorite,
        title: localizations.welcomeTitleTwo,
        description: localizations.welcomeDescriptionTwo,
      ),
      (
        icon: Icons.play_circle_fill,
        title: localizations.welcomeTitleThree,
        description: localizations.welcomeDescriptionThree,
      ),
    ];
    final slide = slides[_index];
    final isLastSlide = _index == slides.length - 1;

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
              _WelcomeSlide(
                icon: slide.icon,
                title: slide.title,
                description: slide.description,
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var index = 0; index < slides.length; index++)
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: index == _index
                            ? colors.primary
                            : colors.outlineVariant,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : () => _continue(slides.length),
                  child: Text(
                    isLastSlide ? localizations.getStarted : localizations.next,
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

class _WelcomeSlide extends StatelessWidget {
  const _WelcomeSlide({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 112, color: theme.colorScheme.primary),
        const SizedBox(height: 32),
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        Text(description, textAlign: TextAlign.center),
      ],
    );
  }
}
