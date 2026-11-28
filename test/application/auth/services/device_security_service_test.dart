import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/application/auth/services/device_security_service.dart';
import 'package:soundify/core/models/device_security_status.dart';
import 'package:soundify/data/auth/adapters/device_security_checker.dart';

void main() {
  for (final status in DeviceSecurityStatus.values) {
    test('${status.name} only warns when a risk was detected', () async {
      final service = DeviceSecurityService(_DeviceSecurityChecker(status));
      final warnings = <DeviceSecurityStatus>[];

      final canProceed = await service.canProceedWithSignIn(
        isAttemptActive: () => true,
        confirmWarning: (status) async {
          warnings.add(status);
          return false;
        },
      );

      final expectedRisk = {
        DeviceSecurityStatus.rootDetected,
        DeviceSecurityStatus.emulatorDetected,
        DeviceSecurityStatus.rootAndEmulatorDetected,
      }.contains(status);
      expect(status.hasDetectedRisk, expectedRisk);
      expect(canProceed, !expectedRisk);
      expect(warnings, expectedRisk ? [status] : isEmpty);
    });
  }

  test('an inactive attempt does not run the platform check', () async {
    final checker = _DeviceSecurityChecker(
      DeviceSecurityStatus.noIssuesDetected,
    );
    final service = DeviceSecurityService(checker);

    expect(
      await service.canProceedWithSignIn(
        isAttemptActive: () => false,
        confirmWarning: _unexpectedWarning,
      ),
      isFalse,
    );
    expect(checker.checks, 0);
  });

  test(
    'status notification invalidating the attempt prevents warning',
    () async {
      final service = DeviceSecurityService(
        _DeviceSecurityChecker(DeviceSecurityStatus.rootDetected),
      );
      var active = true;

      expect(
        await service.canProceedWithSignIn(
          isAttemptActive: () => active,
          onStatus: (_) => active = false,
          confirmWarning: _unexpectedWarning,
        ),
        isFalse,
      );
    },
  );

  test('Proceed does not revive an invalidated attempt', () async {
    final service = DeviceSecurityService(
      _DeviceSecurityChecker(DeviceSecurityStatus.rootDetected),
    );
    var active = true;
    final warningShown = Completer<void>();
    final decision = Completer<bool>();
    final attempt = service.canProceedWithSignIn(
      isAttemptActive: () => active,
      confirmWarning: (_) {
        warningShown.complete();
        return decision.future;
      },
    );
    await warningShown.future;
    active = false;
    decision.complete(true);
    expect(await attempt, isFalse);
  });
}

Future<bool> _unexpectedWarning(DeviceSecurityStatus _) async =>
    fail('Unexpected device warning');

class _DeviceSecurityChecker implements DeviceSecurityChecker {
  _DeviceSecurityChecker(this.status);

  final DeviceSecurityStatus status;
  int checks = 0;

  @override
  Future<DeviceSecurityStatus> checkStatus() async {
    checks++;
    return status;
  }
}
