import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/models/app_notification.dart';
import 'package:luckez/pages/notification_page.dart';
import 'package:luckez/repositories/community_repository.dart';
import 'package:luckez/repositories/notification_repository.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/widgets/app_card.dart';
import 'package:luckez/widgets/notifications/notification_card.dart';
import 'package:luckez/widgets/notifications/notification_skeleton_list.dart';
import 'package:luckez/widgets/notifications/notification_state_message.dart';
import '../support/community_test_session.dart';

AppNotification _notification({
  AppNotificationType type = AppNotificationType.postLike,
  bool isRead = false,
  String title = '',
  String message = 'Notification body',
}) =>
    AppNotification(
      id: 'notification',
      type: type,
      title: title,
      message: message,
      createdAt: DateTime(2026, 1, 2, 3, 4),
      isRead: isRead,
      targetType: AppNotificationTargetType.savedNumber,
    );

Widget _host(Widget child) => MaterialApp(
        home: Scaffold(
      body: Center(child: SizedBox(width: 480, child: child)),
    ));

void main() {
  final icons = {
    AppNotificationType.winningResult: Icons.emoji_events_outlined,
    AppNotificationType.postComment: Icons.mode_comment_outlined,
    AppNotificationType.postLike: Icons.favorite_border,
    AppNotificationType.notice: Icons.campaign_outlined,
  };
  for (final entry in icons.entries) {
    for (final isRead in [false, true]) {
      testWidgets('Card preserves ${entry.key} icon and read styling: $isRead',
          (tester) async {
        var taps = 0;
        await tester.pumpWidget(_host(NotificationCard(
          notification: _notification(type: entry.key, isRead: isRead),
          onTap: () => taps++,
        )));
        expect(find.byIcon(entry.value), findsOneWidget);
        expect(find.text(entry.key.label), findsOneWidget);
        expect(find.text('Notification body'), findsOneWidget);
        expect(find.text('2026.01.02 03:04'), findsOneWidget);
        final card = tester.widget<AppCard>(find.byType(AppCard));
        expect(card.isSelected, !isRead);
        expect(card.backgroundColor,
            isRead ? surfaceColor : mainColor.withValues(alpha: 0.04));
        expect(card.showShadow, isFalse);
        expect(
            tester.widget<Text>(find.text(entry.key.label)).style!.fontWeight,
            isRead ? FontWeight.w800 : FontWeight.w900);
        final dots = tester.widgetList<Container>(find.byType(Container)).where(
              (container) =>
                  container.constraints?.maxWidth == 7 &&
                  container.constraints?.maxHeight == 7,
            );
        expect(dots.length, isRead ? 0 : 1);
        await tester.tap(find.text(entry.key.label));
        expect(taps, 1);
      });
    }
  }

  testWidgets('Explicit title overrides the type label', (tester) async {
    await tester.pumpWidget(_host(NotificationCard(
      notification: _notification(title: 'Custom title'),
      onTap: () {},
    )));
    expect(find.text('Custom title'), findsOneWidget);
    expect(find.text('좋아요'), findsNothing);
  });

  testWidgets('Skeleton keeps five cards and original list padding',
      (tester) async {
    await tester.pumpWidget(_host(const NotificationSkeletonList()));
    expect(find.byType(AppCard), findsNWidgets(5));
    expect(tester.widget<ListView>(find.byType(ListView)).padding,
        const EdgeInsets.fromLTRB(20, 12, 20, 28));
    expect(tester.takeException(), isNull);
  });

  testWidgets('State message preserves its icon and text', (tester) async {
    await tester.pumpWidget(_host(const NotificationStateMessage(
      icon: Icons.notifications_none,
      message: '아직 알림이 없어요',
    )));
    expect(find.byIcon(Icons.notifications_none), findsOneWidget);
    expect(find.text('아직 알림이 없어요'), findsOneWidget);
  });

  for (final width in [320.0, 1024.0]) {
    testWidgets('Notification text fits width $width', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_host(Padding(
        padding: const EdgeInsets.all(20),
        child: NotificationCard(
          notification: _notification(
              title: List.filled(20, 'Long title ').join(),
              message: List.filled(30, 'Long message ').join()),
          onTap: () {},
        ),
      )));
      expect(find.byType(NotificationCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Page retains loading, empty, error, read and target callbacks',
      (tester) async {
    final repository = _Notifications();
    final session = communitySession();
    var opens = 0;
    await tester.pumpWidget(MaterialApp(
        home: NotificationPage(
      userId: 'user',
      session: session,
      notificationRepository: repository,
      communityRepository: _Community(),
      onLoginRequired: () {},
      onSavedNumberNotificationPressed: () => opens++,
    )));
    expect(find.byType(NotificationSkeletonList), findsOneWidget);
    repository.events.add([]);
    await tester.pumpAndSettle();
    expect(find.text('아직 알림이 없어요'), findsOneWidget);
    repository.events.addError(StateError('failed'));
    await tester.pumpAndSettle();
    expect(find.text('알림을 불러오지 못했어요'), findsOneWidget);
    repository.events.add([_notification(title: 'Result')]);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Result'));
    await tester.pumpAndSettle();
    expect(repository.reads, ['user:notification']);
    expect(opens, 1);
    repository.events.add([_notification(title: 'Read result', isRead: true)]);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Read result'));
    await tester.pumpAndSettle();
    expect(repository.reads.length, 1);
    expect(opens, 2);
    await tester.tap(find.text('전체 읽음'));
    await tester.pumpAndSettle();
    expect(repository.markedAll, ['user']);
    expect(repository.watches, 1);
    await tester.pumpWidget(const SizedBox());
    expect(repository.events.hasListener, isFalse);
    await repository.events.close();
    expect(tester.takeException(), isNull);
  });
}

class _Notifications implements NotificationRepository {
  final events = StreamController<List<AppNotification>>.broadcast();
  final reads = <String>[];
  final markedAll = <String>[];
  int watches = 0;

  @override
  Stream<List<AppNotification>> watchNotifications(String userId,
      {int limit = 50}) {
    watches++;
    return events.stream;
  }

  @override
  Future<void> markAsRead(
      {required String userId, required String notificationId}) async {
    reads.add('$userId:$notificationId');
  }

  @override
  Future<void> markAllAsRead(String userId) async {
    markedAll.add(userId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Community implements CommunityRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
