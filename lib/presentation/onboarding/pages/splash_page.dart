import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key, this.onRetry});

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/images/soundify_logo.png',
                  width: 96,
                  height: 96,
                  excludeFromSemantics: true,
                ),
                const SizedBox(height: 20),
                Text(
                  'Soundify',
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                if (onRetry != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    strings.startupPreferencesError,
                    textAlign: TextAlign.center,
                  ),
                  TextButton(onPressed: onRetry, child: Text(strings.retry)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
