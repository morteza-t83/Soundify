import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../application/appearance/stores/appearance_store.dart';
import '../../../core/models/appearance_theme.dart';
import '../../l10n/app_localizations.dart';
import '../widgets/language_selector.dart';

class AppearanceSettingsDialog extends StatelessWidget {
  const AppearanceSettingsDialog({super.key});

  Future<void> _setTheme(BuildContext context, AppearanceTheme theme) async {
    try {
      await context.read<AppearanceStore>().setTheme(theme);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.themeSaveError)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final store = context.watch<AppearanceStore>();
    return AlertDialog(
      title: Text(strings.appearanceSettings),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(strings.language)),
              const LanguageSelector(enabled: true),
            ],
          ),
          const SizedBox(height: 16),
          InputDecorator(
            decoration: InputDecoration(labelText: strings.theme),
            child: DropdownButton<AppearanceTheme>(
              value: store.theme,
              isExpanded: true,
              items: [
                for (final theme in AppearanceTheme.values)
                  DropdownMenuItem(
                    value: theme,
                    child: Text(switch (theme) {
                      AppearanceTheme.system => strings.themeSystem,
                      AppearanceTheme.light => strings.themeLight,
                      AppearanceTheme.dark => strings.themeDark,
                    }),
                  ),
              ],
              onChanged: store.isSavingTheme
                  ? null
                  : (theme) {
                      if (theme != null) _setTheme(context, theme);
                    },
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.close),
        ),
      ],
    );
  }
}
