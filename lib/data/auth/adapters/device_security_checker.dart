import '../../../core/models/device_security_status.dart';

abstract interface class DeviceSecurityChecker {
  Future<DeviceSecurityStatus> checkStatus();
}
