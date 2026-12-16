import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/models/app_notification.dart';
import 'package:luckez/models/session_state.dart';
import 'package:luckez/pages/notification_page.dart';
import 'package:luckez/repositories/community_repository.dart';
import 'package:luckez/repositories/notification_repository.dart';
import 'package:luckez/widgets/notifications/notification_card.dart';
import 'package:luckez/widgets/notifications/notification_skeleton_list.dart';
import '../support/community_test_session.dart';

AppNotification _item(String title, {String id = 'item'}) => AppNotification(
      id: id,
      type: AppNotificationType.winningResult,
      title: title,
      message: 'Body',
      createdAt: DateTime(2026, 1, 1),
      targetType: AppNotificationTargetType.savedNumber,
    );

Widget _page(_Repository repository, ValueNotifier<SessionState> session,
        VoidCallback onOpen,
        {String owner = 'user'}) =>
    MaterialApp(
        home: NotificationPage(
      userId: owner,
      session: session,
      notificationRepository: repository,
      communityRepository: _Community(),
      onLoginRequired: () {},
      onSavedNumberNotificationPressed: onOpen,
    ));

void main() {
  testWidgets(
      'Metadata changes and read progress preserve scroll and subscription',
      (tester) async {
    final repository = _Repository();
    addTearDown(repository.dispose);
    final session = communitySession();
    final pending = repository.pendingRead = Completer<void>();
    var opens = 0;
    await tester.pumpWidget(_page(repository, session, () => opens++));
    repository.events
        .add(List.generate(20, (index) => _item('Item $index', id: '$index')));
    await tester.pumpAndSettle();
    final position =
        tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    position.jumpTo(200);
    await tester.pumpAndSettle();
    session.value = const SessionState(userId: 'user', displayName: 'Renamed');
    await tester.pumpAndSettle();
    expect(repository.watches, 1);
    expect(position.pixels, 200);
    tester
        .widget<NotificationCard>(find.byType(NotificationCard).first)
        .onTap();
    await tester.pump();
    expect(position.pixels, 200);
    pending.complete();
    await tester.pumpAndSettle();
    expect(opens, 1);
    expect(position.pixels, 200);
    expect(repository.watches, 1);
  });

  testWidgets('Inactive owner never starts a notification subscription',
      (tester) async {
    final repository = _Repository();
    addTearDown(repository.dispose);
    await tester.pumpWidget(
        _page(repository, communitySession(userId: 'other'), () {}));
    expect(repository.watches, 0);
    expect(find.text('다른 계정으로 변경됐어요'), findsOneWidget);
  });

  testWidgets(
      'Individual read prevents duplicate taps and retries after failure',
      (tester) async {
    final repository = _Repository();
    addTearDown(repository.dispose);
    final session = communitySession();
    var opens = 0;
    final pending = repository.pendingRead = Completer<void>();
    await tester.pumpWidget(_page(repository, session, () => opens++));
    repository.events.add([_item('Result')]);
    await tester.pumpAndSettle();
    final tap =
        tester.widget<NotificationCard>(find.byType(NotificationCard)).onTap;
    tap();
    tap();
    await tester.pump();
    expect(repository.reads, 1);
    expect(opens, 0);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, '전체 읽음'))
            .onPressed,
        isNull);
    pending.completeError(StateError('failure'));
    await tester.pumpAndSettle();
    expect(find.text('알림 처리에 실패했어요'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(opens, 0);
    repository.pendingRead = null;
    await tester.tap(find.text('Result'));
    await tester.pumpAndSettle();
    expect(repository.reads, 2);
    expect(opens, 1);
    expect(repository.watches, 1);
  });

  testWidgets(
      'Bulk read blocks individual reads and permits retry after failure',
      (tester) async {
    final repository = _Repository();
    addTearDown(repository.dispose);
    final pending = repository.pendingBulk = Completer<void>();
    var opens = 0;
    await tester
        .pumpWidget(_page(repository, communitySession(), () => opens++));
    repository.events.add([_item('Result')]);
    await tester.pumpAndSettle();
    final markAll = tester
        .widget<TextButton>(find.widgetWithText(TextButton, '전체 읽음'))
        .onPressed!;
    final tap =
        tester.widget<NotificationCard>(find.byType(NotificationCard)).onTap;
    markAll();
    markAll();
    tap();
    await tester.pump();
    expect(repository.bulkReads, 1);
    expect(repository.reads, 0);
    expect(find.text('처리 중'), findsOneWidget);
    expect(
        tester.widget<NotificationCard>(find.byType(NotificationCard)).enabled,
        isFalse);
    pending.completeError(StateError('failure'));
    await tester.pumpAndSettle();
    expect(find.text('전체 읽음 처리에 실패했어요'), findsOneWidget);
    repository.pendingBulk = null;
    await tester.tap(find.text('전체 읽음'));
    await tester.pumpAndSettle();
    expect(repository.bulkReads, 2);
    expect(opens, 0);
  });

  for (final fails in [false, true]) {
    testWidgets('Account change ignores late read completion: failure $fails',
        (tester) async {
      final repository = _Repository();
      addTearDown(repository.dispose);
      final session = communitySession();
      final pending = repository.pendingRead = Completer<void>();
      var opens = 0;
      await tester.pumpWidget(_page(repository, session, () => opens++));
      repository.events.add([_item('Old private item')]);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Old private item'));
      await tester.pump();
      session.value = const SessionState(userId: 'another');
      await tester.pumpAndSettle();
      expect(find.text('Old private item'), findsNothing);
      expect(repository.events.hasListener, isFalse);
      if (fails) {
        pending.completeError(StateError('late failure'));
      } else {
        pending.complete();
      }
      await tester.pumpAndSettle();
      expect(opens, 0);
      expect(find.text('알림 처리에 실패했어요'), findsNothing);
      expect(find.text('다른 계정으로 변경됐어요'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
      'Repository replacement clears list and isolates pending operations',
      (tester) async {
    final first = _Repository();
    final second = _Repository();
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    final old = first.pendingRead = Completer<void>();
    final current = second.pendingRead = Completer<void>();
    final session = communitySession();
    var opens = 0;
    await tester.pumpWidget(_page(first, session, () => opens++));
    first.events.add([_item('Old item')]);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Old item'));
    await tester.pump();
    await tester.pumpWidget(_page(second, session, () => opens++));
    expect(find.text('Old item'), findsNothing);
    expect(find.byType(NotificationSkeletonList), findsOneWidget);
    expect(first.events.hasListener, isFalse);
    second.events.add([_item('New item')]);
    await tester.pumpAndSettle();
    await tester.tap(find.text('New item'));
    await tester.pump();
    old.complete();
    await tester.pump();
    expect(opens, 0);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    current.complete();
    await tester.pumpAndSettle();
    expect(opens, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Disposal ignores read completion and cancels the stream',
      (tester) async {
    final repository = _Repository();
    addTearDown(repository.dispose);
    final pending = repository.pendingRead = Completer<void>();
    var opens = 0;
    await tester
        .pumpWidget(_page(repository, communitySession(), () => opens++));
    repository.events.add([_item('Result')]);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Result'));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    expect(repository.events.hasListener, isFalse);
    pending.complete();
    await tester.pump();
    expect(opens, 0);
    expect(tester.takeException(), isNull);
  });
}

class _Repository implements NotificationRepository {
  final events = StreamController<List<AppNotification>>.broadcast();
  Completer<void>? pendingRead;
  Completer<void>? pendingBulk;
  int watches = 0;
  int reads = 0;
  int bulkReads = 0;
  @override
  Stream<List<AppNotification>> watchNotifications(String id,
      {int limit = 50}) {
    watches++;
    return events.stream;
  }

  @override
  Future<void> markAsRead(
      {required String userId, required String notificationId}) {
    reads++;
    return pendingRead?.future ?? Future.value();
  }

  @override
  Future<void> markAllAsRead(String userId) {
    bulkReads++;
    return pendingBulk?.future ?? Future.value();
  }

  Future<void> dispose() => events.close();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Community implements CommunityRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
