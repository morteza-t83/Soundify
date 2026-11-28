import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key, required this.onStart});

  final Future<void> Function() onStart;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _start();
    });
  }

  Future<void> _start() async {
    try {
      await widget.onStart();
    } catch (error) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  void _retry() {
    if (!_loadFailed) return;
    setState(() => _loadFailed = false);
    _start();
  }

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
                if (_loadFailed) ...[
                  const SizedBox(height: 16),
                  Text(
                    strings.startupPreferencesError,
                    textAlign: TextAlign.center,
                  ),
                  TextButton(onPressed: _retry, child: Text(strings.retry)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
