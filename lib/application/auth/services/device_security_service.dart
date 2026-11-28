import '../../../core/models/device_security_status.dart';
import '../../../data/auth/adapters/device_security_checker.dart';

class DeviceSecurityService {
  const DeviceSecurityService(this._checker);

  final DeviceSecurityChecker _checker;

  Future<DeviceSecurityStatus> checkStatus() => _checker.checkStatus();

  Future<bool> canProceedWithSignIn({
    required bool Function() isCurrent,
    required Future<bool> Function(DeviceSecurityStatus) confirmWarning,
    void Function(DeviceSecurityStatus)? onStatus,
  }) async {
    final status = await checkStatus();
    if (!isCurrent()) return false;
    onStatus?.call(status);
    return switch (status) {
      DeviceSecurityStatus.noIssuesDetected ||
      DeviceSecurityStatus.unavailable => true,
      DeviceSecurityStatus.rootDetected ||
      DeviceSecurityStatus.emulatorDetected ||
      DeviceSecurityStatus.rootAndEmulatorDetected => confirmWarning(status),
    };
  }
}
