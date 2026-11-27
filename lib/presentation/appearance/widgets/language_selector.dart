import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../application/appearance/stores/appearance_store.dart';
import '../../l10n/app_localizations.dart';

class LanguageSelector extends StatelessWidget {
  const LanguageSelector({super.key, required this.enabled});

  final bool enabled;

  static const _nativeNames = {'en': 'English', 'fa': 'فارسی'};

  Future<void> _selectLanguage(BuildContext context, Locale locale) async {
    final store = context.read<AppearanceStore>();
    try {
      await store.setLanguage(locale);
    } catch (_) {
      if (!context.mounted) return;
      final strings = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.languageSaveError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final saving = context.select(
      (AppearanceStore store) => store.isSavingLanguage,
    );
    return PopupMenuButton<Locale>(
      enabled: enabled && !saving,
      tooltip: AppLocalizations.of(context)!.language,
      icon: const Icon(Icons.language),
      onSelected: (locale) => _selectLanguage(context, locale),
      itemBuilder: (context) {
        final currentLocale = Localizations.localeOf(context);
        return [
          for (final locale in AppLocalizations.supportedLocales)
            PopupMenuItem(
              value: locale,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _nativeNames[locale.languageCode] ??
                          locale.toLanguageTag(),
                    ),
                  ),
                  if (currentLocale == locale)
                    const Icon(Icons.check, size: 18),
                ],
              ),
            ),
        ];
      },
    );
  }
}
