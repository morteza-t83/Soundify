import 'package:flutter/material.dart';

import '../../../application/appearance/stores/appearance_store.dart';
import '../../l10n/app_localizations.dart';

class LanguageSelector extends StatelessWidget {
  const LanguageSelector({super.key, required this.appearanceStore});

  final AppearanceStore appearanceStore;

  static const _nativeNames = {'en': 'English', 'fa': 'فارسی'};

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<Locale>(
      tooltip: AppLocalizations.of(context)!.language,
      icon: const Icon(Icons.language),
      onSelected: appearanceStore.setLanguage,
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
