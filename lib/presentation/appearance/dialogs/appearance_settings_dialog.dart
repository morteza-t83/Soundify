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
    String themeLabel(AppearanceTheme theme) => switch (theme) {
      AppearanceTheme.system => strings.themeSystem,
      AppearanceTheme.light => strings.themeLight,
      AppearanceTheme.dark => strings.themeDark,
    };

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
          PopupMenuButton<AppearanceTheme>(
            enabled: !store.isSavingTheme,
            position: PopupMenuPosition.under,
            tooltip: strings.theme,
            onSelected: (theme) => _setTheme(context, theme),
            itemBuilder: (_) => [
              for (final theme in AppearanceTheme.values)
                CheckedPopupMenuItem(
                  value: theme,
                  checked: theme == store.theme,
                  child: Text(themeLabel(theme)),
                ),
            ],
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: strings.theme,
                enabled: !store.isSavingTheme,
              ),
              child: Row(
                children: [
                  Expanded(child: Text(themeLabel(store.theme))),
                  const Icon(Icons.arrow_drop_down),
                ],
              ),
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
