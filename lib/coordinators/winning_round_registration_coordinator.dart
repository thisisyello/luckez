import 'package:luckez/controllers/saved_numbers_controller.dart';
import 'package:luckez/controllers/session_controller.dart';
import 'package:luckez/controllers/winning_rounds_controller.dart';
import 'package:luckez/models/lotto_result_status.dart';
import 'package:luckez/models/lotto_winning_round.dart';
import 'package:luckez/models/winning_round_registration_result.dart';
import 'package:luckez/repositories/notification_repository.dart';

class WinningRoundRegistrationCoordinator {
  WinningRoundRegistrationCoordinator({
    required SessionController sessionController,
    required WinningRoundsController winningRoundsController,
    required SavedNumbersController savedNumbersController,
    required NotificationRepository notificationRepository,
  })  : _sessionController = sessionController,
        _winningRoundsController = winningRoundsController,
        _savedNumbersController = savedNumbersController,
        _notificationRepository = notificationRepository;

  final SessionController _sessionController;
  final WinningRoundsController _winningRoundsController;
  final SavedNumbersController _savedNumbersController;
  final NotificationRepository _notificationRepository;
  bool _isDisposed = false;

  Future<WinningRoundRegistrationResult> register(
      LottoWinningRound round) async {
    if (_isDisposed) throw StateError('Coordinator has been disposed.');
    final userId = _sessionController.userId;
    final isUpdate = _winningRoundsController.findRound(round.round) != null;

    // 등록 자체가 실패하면 호출한 화면에서 재시도할 수 있도록 예외를 전달합니다.
    await _winningRoundsController.saveWinningRound(round);
    final status = await _postProcess(round, userId);
    return WinningRoundRegistrationResult(
      isUpdate: isUpdate,
      postProcessingStatus: status,
    );
  }

  bool _canContinue(String userId) =>
      !_isDisposed && _sessionController.userId == userId;

  Future<WinningRoundPostProcessingStatus> _postProcess(
    LottoWinningRound round,
    String? userId,
  ) async {
    if (userId == null || !_canContinue(userId)) {
      return WinningRoundPostProcessingStatus.skipped;
    }

    final ({
      int savedNumbersCount,
      LottoResultStatus bestResultStatus
    })? summary;
    try {
      summary = await _savedNumbersController.refreshResults(round);
    } catch (_) {
      return _canContinue(userId)
          ? WinningRoundPostProcessingStatus.resultRefreshFailed
          : WinningRoundPostProcessingStatus.skipped;
    }
    if (summary == null || !_canContinue(userId)) {
      return WinningRoundPostProcessingStatus.skipped;
    }

    // 저장 번호 결과 갱신이 완료된 경우에만 현재 사용자의 결과 알림을 만듭니다.
    try {
      await _notificationRepository.createWinningResultNotification(
        userId: userId,
        round: round.round,
        savedNumbersCount: summary.savedNumbersCount,
        bestResultStatus: summary.bestResultStatus,
      );
      return _canContinue(userId)
          ? WinningRoundPostProcessingStatus.completed
          : WinningRoundPostProcessingStatus.skipped;
    } catch (_) {
      return _canContinue(userId)
          ? WinningRoundPostProcessingStatus.notificationFailed
          : WinningRoundPostProcessingStatus.skipped;
    }
  }

  void dispose() {
    _isDisposed = true;
  }
}
