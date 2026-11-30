import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../application/auth/stores/session_store.dart';
import '../../../core/models/device_security_status.dart';
import '../../appearance/dialogs/appearance_settings_dialog.dart';
import '../../l10n/app_localizations.dart';
import '../view_models/profile_view_model.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> _signOut(BuildContext context) async {
    final strings = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<SessionStore>().signOut();
    } on Exception {
      if (messenger.mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(strings.signOutStorageError)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final model = context.watch<ProfileViewModel>();
    final profile = model.profile;
    return Scaffold(
      appBar: AppBar(title: Text(strings.profile)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            strings.accountInformation,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (model.isLoading) const LinearProgressIndicator(),
          if (profile != null) ...[
            if (profile.displayName case final name?)
              ListTile(title: Text(strings.displayName), subtitle: Text(name)),
            ListTile(
              title: Text(strings.username),
              subtitle: Text(profile.username),
            ),
            ListTile(title: Text(strings.email), subtitle: Text(profile.email)),
            ListTile(
              title: Text(strings.emailVerificationStatus),
              subtitle: Text(
                profile.isVerified ? strings.verified : strings.notVerified,
              ),
            ),
          ],
          if (model.hasFailed) ...[
            Text(strings.profileLoadError),
            TextButton(onPressed: model.load, child: Text(strings.retry)),
          ],
          const SizedBox(height: 24),
          Text(
            strings.securitySettings,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          SwitchListTile(
            title: Text(strings.biometricEnabled),
            value: model.biometricEnabled,
            onChanged: model.biometricBusy || !model.biometricAvailable
                ? null
                : model.setBiometrics,
            subtitle: !model.biometricAvailable || model.biometricFailed
                ? Text(strings.biometricUnavailable)
                : null,
          ),
          ListTile(
            leading: const Icon(Icons.security),
            title: Text(strings.deviceSecurityStatus),
            subtitle: Text(switch (model.deviceStatus) {
              null => strings.pleaseWait,
              DeviceSecurityStatus.noIssuesDetected =>
                strings.deviceNoIssuesDetected,
              DeviceSecurityStatus.rootDetected => strings.rootStatusDetected,
              DeviceSecurityStatus.emulatorDetected =>
                strings.emulatorStatusDetected,
              DeviceSecurityStatus.rootAndEmulatorDetected =>
                strings.rootAndEmulatorStatusDetected,
              DeviceSecurityStatus.unavailable =>
                strings.deviceSecurityUnavailable,
            }),
          ),
          const SizedBox(height: 24),
          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: Text(strings.appearanceSettings),
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => const AppearanceSettingsDialog(),
            ),
          ),
          FilledButton.icon(
            onPressed: () => unawaited(_signOut(context)),
            icon: const Icon(Icons.logout),
            label: Text(strings.signOut),
          ),
        ],
      ),
    );
  }
}
