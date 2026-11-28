enum DeviceSecurityStatus {
  noIssuesDetected,
  rootDetected,
  emulatorDetected,
  rootAndEmulatorDetected,
  unavailable;

  bool get hasDetectedRisk => switch (this) {
    rootDetected || emulatorDetected || rootAndEmulatorDetected => true,
    noIssuesDetected || unavailable => false,
  };
}
