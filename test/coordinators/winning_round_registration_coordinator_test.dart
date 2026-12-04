import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/controllers/saved_numbers_controller.dart';
import 'package:luckez/controllers/session_controller.dart';
import 'package:luckez/controllers/winning_rounds_controller.dart';
import 'package:luckez/coordinators/winning_round_registration_coordinator.dart';
import 'package:luckez/models/lotto_result_status.dart';
import 'package:luckez/models/lotto_winning_round.dart';
import 'package:luckez/models/winning_round_registration_result.dart';
import 'package:luckez/repositories/notification_repository.dart';

void main() {
  const round = LottoWinningRound(
      round: 100, numbers: [1, 2, 3, 4, 5, 6], bonusNumber: 7);
  late List<String> events;
  late _Session session;
  late _WinningRounds winning;
  late _SavedNumbers saved;
  late _Notifications notifications;
  late WinningRoundRegistrationCoordinator coordinator;

  Future<void> flush() => Future<void>.delayed(Duration.zero);

  setUp(() {
    events = [];
    session = _Session();
    winning = _WinningRounds(events);
    saved = _SavedNumbers(events);
    notifications = _Notifications(events);
    coordinator = WinningRoundRegistrationCoordinator(
      sessionController: session,
      winningRoundsController: winning,
      savedNumbersController: saved,
      notificationRepository: notifications,
    );
  });
  tearDown(() => coordinator.dispose());

  test('Saves, refreshes and notifies in order for the current user only',
      () async {
    final result = await coordinator.register(round);
    expect(events, ['save', 'refresh', 'notify']);
    expect(result.isUpdate, isFalse);
    expect(result.postProcessingStatus,
        WinningRoundPostProcessingStatus.completed);
    expect(winning.saved, same(round));
    expect(saved.refreshed, same(round));
    expect(notifications.created, [
      (
        userId: 'admin',
        round: 100,
        count: 2,
        status: LottoResultStatus.first,
      )
    ]);
  });

  test('Detects existing round before saving', () async {
    winning.existing = round;
    final result = await coordinator.register(round);
    expect(result.isUpdate, isTrue);
    expect(result.postProcessingStatus,
        WinningRoundPostProcessingStatus.completed);
  });

  test('Save failure propagates and stops all post-processing', () async {
    winning.fail = true;
    await expectLater(coordinator.register(round), throwsStateError);
    expect(events, ['save']);
    expect(notifications.created, isEmpty);
  });

  test('Refresh failure is distinguished from registration failure', () async {
    saved.fail = true;
    final result = await coordinator.register(round);
    expect(events, ['save', 'refresh']);
    expect(result.postProcessingStatus,
        WinningRoundPostProcessingStatus.resultRefreshFailed);
    expect(winning.saved, same(round));
    expect(notifications.created, isEmpty);
  });

  test('Notification failure preserves completed registration and refresh',
      () async {
    notifications.fail = true;
    final result = await coordinator.register(round);
    expect(events, ['save', 'refresh', 'notify']);
    expect(result.postProcessingStatus,
        WinningRoundPostProcessingStatus.notificationFailed);
    expect(winning.saved, same(round));
    expect(saved.refreshed, same(round));
  });

  test('No matching saved numbers means no result notification', () async {
    saved.summary = null;
    final result = await coordinator.register(round);
    expect(events, ['save', 'refresh']);
    expect(
        result.postProcessingStatus, WinningRoundPostProcessingStatus.skipped);
    expect(notifications.created, isEmpty);
  });

  test('Signed-out session skips user-specific post-processing', () async {
    session.userId = null;
    final result = await coordinator.register(round);
    expect(events, ['save']);
    expect(
        result.postProcessingStatus, WinningRoundPostProcessingStatus.skipped);
  });

  test('Account change while saving skips refresh and notification', () async {
    final pending = Completer<void>();
    winning.pending = pending.future;
    final request = coordinator.register(round);
    session.userId = 'another-user';
    pending.complete();
    final result = await request;
    expect(events, ['save']);
    expect(
        result.postProcessingStatus, WinningRoundPostProcessingStatus.skipped);
  });

  test('Logout while refreshing skips notification', () async {
    final pending = Completer<void>();
    saved.pending = pending.future;
    final request = coordinator.register(round);
    await flush();
    session.userId = null;
    pending.complete();
    final result = await request;
    expect(events, ['save', 'refresh']);
    expect(
        result.postProcessingStatus, WinningRoundPostProcessingStatus.skipped);
  });

  test(
      'Late refresh failure after account change is not a current-user warning',
      () async {
    final pending = Completer<void>();
    saved.pending = pending.future;
    saved.fail = true;
    final request = coordinator.register(round);
    await flush();
    session.userId = 'another-user';
    pending.complete();
    final result = await request;
    expect(
        result.postProcessingStatus, WinningRoundPostProcessingStatus.skipped);
    expect(notifications.created, isEmpty);
  });

  test('Disposal while saving stops post-processing', () async {
    final pending = Completer<void>();
    winning.pending = pending.future;
    final request = coordinator.register(round);
    coordinator.dispose();
    pending.complete();
    final result = await request;
    expect(events, ['save']);
    expect(
        result.postProcessingStatus, WinningRoundPostProcessingStatus.skipped);
  });

  test('Disposal while refreshing prevents a later notification', () async {
    final pending = Completer<void>();
    saved.pending = pending.future;
    final request = coordinator.register(round);
    await flush();
    coordinator.dispose();
    pending.complete();
    final result = await request;
    expect(events, ['save', 'refresh']);
    expect(
        result.postProcessingStatus, WinningRoundPostProcessingStatus.skipped);
  });

  test('Disposed coordinator rejects new registration', () async {
    coordinator.dispose();
    await expectLater(coordinator.register(round), throwsStateError);
    expect(events, isEmpty);
  });

  test(
      'Notification failure after account change is not a current-user warning',
      () async {
    final pending = Completer<void>();
    notifications.pending = pending.future;
    notifications.fail = true;
    final request = coordinator.register(round);
    await flush();
    expect(events, ['save', 'refresh', 'notify']);
    session.userId = 'another-user';
    pending.complete();
    final result = await request;
    expect(
        result.postProcessingStatus, WinningRoundPostProcessingStatus.skipped);
  });
}

class _Session implements SessionController {
  @override
  String? userId = 'admin';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _WinningRounds implements WinningRoundsController {
  _WinningRounds(this.events);
  final List<String> events;
  LottoWinningRound? existing;
  LottoWinningRound? saved;
  Future<void>? pending;
  bool fail = false;

  @override
  LottoWinningRound? findRound(int? round) =>
      existing?.round == round ? existing : null;

  @override
  Future<void> saveWinningRound(LottoWinningRound round) async {
    events.add('save');
    if (fail) throw StateError('save failed');
    await pending;
    saved = round;
    existing = round;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SavedNumbers implements SavedNumbersController {
  _SavedNumbers(this.events);
  final List<String> events;
  LottoWinningRound? refreshed;
  Future<void>? pending;
  bool fail = false;
  ({int savedNumbersCount, LottoResultStatus bestResultStatus})? summary = (
    savedNumbersCount: 2,
    bestResultStatus: LottoResultStatus.first,
  );

  @override
  Future<({int savedNumbersCount, LottoResultStatus bestResultStatus})?>
      refreshResults(LottoWinningRound round) async {
    events.add('refresh');
    await pending;
    if (fail) throw StateError('refresh failed');
    refreshed = round;
    return summary;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Notifications implements NotificationRepository {
  _Notifications(this.events);
  final List<String> events;
  final created =
      <({String userId, int round, int count, LottoResultStatus status})>[];
  Future<void>? pending;
  bool fail = false;

  @override
  Future<void> createWinningResultNotification({
    required String userId,
    required int round,
    required int savedNumbersCount,
    required LottoResultStatus bestResultStatus,
  }) async {
    events.add('notify');
    await pending;
    if (fail) throw StateError('notification failed');
    created.add((
      userId: userId,
      round: round,
      count: savedNumbersCount,
      status: bestResultStatus
    ));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
