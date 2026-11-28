import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../core/models/device_security_status.dart';
import 'device_security_checker.dart';

class AndroidDeviceSecurityChecker implements DeviceSecurityChecker {
  const AndroidDeviceSecurityChecker();

  static const _channel = MethodChannel('soundify/device_security');

  @override
  Future<DeviceSecurityStatus> checkStatus() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return DeviceSecurityStatus.unavailable;
    }

    try {
      final response = await _channel.invokeMethod<Object>('checkStatus');
      return switch (response) {
        {'rootDetected': true, 'emulatorDetected': true} =>
          DeviceSecurityStatus.rootAndEmulatorDetected,
        {'rootDetected': true, 'emulatorDetected': false} =>
          DeviceSecurityStatus.rootDetected,
        {'rootDetected': false, 'emulatorDetected': true} =>
          DeviceSecurityStatus.emulatorDetected,
        {'rootDetected': false, 'emulatorDetected': false} =>
          DeviceSecurityStatus.noIssuesDetected,
        _ => DeviceSecurityStatus.unavailable,
      };
    } on PlatformException {
      return DeviceSecurityStatus.unavailable;
    } on MissingPluginException {
      return DeviceSecurityStatus.unavailable;
    }
  }
}
