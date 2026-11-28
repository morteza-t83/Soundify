import 'package:flutter/material.dart';

import '../../../core/models/device_security_status.dart';
import '../../l10n/app_localizations.dart';

class DeviceSecurityWarningDialog extends StatelessWidget {
  const DeviceSecurityWarningDialog({super.key, required this.status});

  final DeviceSecurityStatus status;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final message = switch (status) {
      DeviceSecurityStatus.rootDetected => strings.deviceRootDetected,
      DeviceSecurityStatus.emulatorDetected => strings.deviceEmulatorDetected,
      DeviceSecurityStatus.rootAndEmulatorDetected =>
        strings.deviceRootAndEmulatorDetected,
      _ => throw ArgumentError.value(status, 'status'),
    };

    return AlertDialog(
      title: Text(strings.deviceSecurityWarning),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(strings.proceed),
        ),
      ],
    );
  }
}
