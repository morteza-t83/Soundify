import '../../../core/models/device_security_status.dart';
import '../../../data/auth/adapters/device_security_checker.dart';

class DeviceSecurityService {
  const DeviceSecurityService(this._checker);

  final DeviceSecurityChecker _checker;

  Future<DeviceSecurityStatus> checkStatus() => _checker.checkStatus();

  Future<bool> canProceedWithSignIn({
    required bool Function() isAttemptActive,
    required Future<bool> Function(DeviceSecurityStatus) confirmWarning,
    void Function(DeviceSecurityStatus)? onStatus,
  }) async {
    if (!isAttemptActive()) return false;
    final status = await checkStatus();
    if (!isAttemptActive()) return false;
    onStatus?.call(status);
    if (!isAttemptActive()) return false;
    if (!status.hasDetectedRisk) return true;
    final proceed = await confirmWarning(status);
    return isAttemptActive() && proceed;
  }
}
