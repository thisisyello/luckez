enum WinningRoundPostProcessingStatus {
  completed,
  skipped,
  resultRefreshFailed,
  notificationFailed,
}

class WinningRoundRegistrationResult {
  const WinningRoundRegistrationResult({
    required this.isUpdate,
    required this.postProcessingStatus,
  });

  final bool isUpdate;
  final WinningRoundPostProcessingStatus postProcessingStatus;
}
