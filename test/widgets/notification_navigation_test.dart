import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/models/app_notification.dart';
import 'package:luckez/models/community_comment.dart';
import 'package:luckez/models/community_post.dart';
import 'package:luckez/models/session_state.dart';
import 'package:luckez/pages/community_post_detail_page.dart';
import 'package:luckez/pages/notification_page.dart';
import 'package:luckez/repositories/community_repository.dart';
import 'package:luckez/repositories/notification_repository.dart';
import 'package:luckez/widgets/notifications/notification_card.dart';
import '../support/community_test_session.dart';

AppNotification _notification(
        {String? targetType, String? targetId, bool read = false}) =>
    AppNotification(
        id: 'notification',
        type: AppNotificationType.notice,
        title: 'Notification',
        message: 'Body',
        createdAt: DateTime(2026, 1, 1),
        targetType: targetType,
        targetId: targetId,
        isRead: read);

CommunityPost _post() => CommunityPost(
    id: 'post',
    title: 'Post title',
    content: 'Content',
    authorId: 'other',
    authorName: 'Author',
    likeCount: 0,
    commentCount: 0,
    createdAt: DateTime(2026, 1, 1));

Widget _page(_Notifications notifications, _Community community,
        ValueNotifier<SessionState> session,
        {VoidCallback? onSaved, GlobalKey<NavigatorState>? navigator}) =>
    MaterialApp(
        navigatorKey: navigator,
        home: NotificationPage(
          userId: 'user',
          session: session,
          notificationRepository: notifications,
          communityRepository: community,
          onLoginRequired: () {},
          onSavedNumberNotificationPressed: onSaved ?? () {},
        ));

void main() {
  for (final read in [false, true]) {
    testWidgets(
        'Saved number notification keeps tab callback after read: $read',
        (tester) async {
      final notifications = _Notifications(_notification(
        targetType: AppNotificationTargetType.savedNumber,
        read: read,
      ));
      final community = _Community();
      var opens = 0;
      await tester.pumpWidget(_page(
          notifications, community, communitySession(),
          onSaved: () => opens++));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Notification'));
      await tester.pumpAndSettle();
      expect(opens, 1);
      expect(notifications.reads, read ? 0 : 1);
      expect(community.fetches, 0);
    });
  }

  for (final target in <(String?, String?)>[
    (null, null),
    ('unknown', 'id'),
    (AppNotificationTargetType.notice, 'id'),
    (AppNotificationTargetType.communityComment, 'comment'),
    (AppNotificationTargetType.communityPost, null),
    (AppNotificationTargetType.communityPost, ''),
  ]) {
    testWidgets('Unsupported target retains guidance: $target', (tester) async {
      final notifications = _Notifications(
          _notification(targetType: target.$1, targetId: target.$2));
      final community = _Community();
      await tester
          .pumpWidget(_page(notifications, community, communitySession()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Notification'));
      await tester.pumpAndSettle();
      expect(find.text('연결 화면은 준비 중이에요'), findsOneWidget);
      expect(notifications.reads, 1);
      expect(community.fetches, 0);
    });
  }

  testWidgets(
      'Read finishes before fetching and duplicate clicks open only one detail',
      (tester) async {
    final notifications = _Notifications(_notification(
        targetType: AppNotificationTargetType.communityPost, targetId: 'post'));
    final read = notifications.pendingRead = Completer<void>();
    final community = _Community()..pending = Completer<CommunityPost?>();
    await tester
        .pumpWidget(_page(notifications, community, communitySession()));
    await tester.pumpAndSettle();
    final tap =
        tester.widget<NotificationCard>(find.byType(NotificationCard)).onTap;
    tap();
    tap();
    await tester.pump();
    expect(notifications.reads, 1);
    expect(community.fetches, 0);
    read.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(community.fetches, 1);
    community.pending!.complete(_post());
    await tester.pumpAndSettle();
    expect(find.byType(CommunityPostDetailPage), findsOneWidget);
    expect(find.text('Post title'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(NotificationPage), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final failure in [false, true]) {
    testWidgets(
        'Shared community lookup keeps missing and error feedback: $failure',
        (tester) async {
      final notifications = _Notifications(_notification(
          targetType: AppNotificationTargetType.communityPost,
          targetId: 'post',
          read: true));
      final community = _Community()..fails = failure;
      await tester
          .pumpWidget(_page(notifications, community, communitySession()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Notification'));
      await tester.pumpAndSettle();
      expect(find.text(failure ? '게시글을 불러오지 못했어요' : '게시글을 찾을 수 없어요'),
          findsOneWidget);
      expect(find.byType(NotificationPage), findsOneWidget);
      expect(find.byType(CommunityPostDetailPage), findsNothing);
      expect(notifications.reads, 0);
    });
  }

  for (final invalidation in [
    'session',
    'repository',
    'community',
    'cancel',
    'dispose'
  ]) {
    testWidgets('Late target lookup does not navigate after $invalidation',
        (tester) async {
      final item = _notification(
          targetType: AppNotificationTargetType.communityPost,
          targetId: 'post',
          read: true);
      final notifications = _Notifications(item);
      final community = _Community()..pending = Completer<CommunityPost?>();
      final session = communitySession();
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
          _page(notifications, community, session, navigator: navigator));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Notification'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(community.fetches, 1);
      if (invalidation == 'session') {
        session.value = const SessionState();
        session.value = const SessionState(userId: 'user');
        await tester.pump();
      } else if (invalidation == 'repository') {
        await tester.pumpWidget(_page(_Notifications(item), community, session,
            navigator: navigator));
      } else if (invalidation == 'community') {
        await tester.pumpWidget(
            _page(notifications, _Community(), session, navigator: navigator));
      } else if (invalidation == 'cancel') {
        await navigator.currentState!.maybePop();
        await tester.pump();
      } else {
        await tester.pumpWidget(const SizedBox());
      }
      community.pending!.complete(_post());
      await tester.pumpAndSettle();
      expect(find.byType(CommunityPostDetailPage), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}

class _Notifications implements NotificationRepository {
  _Notifications(this.notification);
  final AppNotification notification;
  Completer<void>? pendingRead;
  int reads = 0;
  @override
  Stream<List<AppNotification>> watchNotifications(String userId,
          {int limit = 50}) =>
      Stream.value([notification]);
  @override
  Future<void> markAsRead(
      {required String userId, required String notificationId}) {
    reads++;
    return pendingRead?.future ?? Future.value();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Community implements CommunityRepository {
  Completer<CommunityPost?>? pending;
  bool fails = false;
  int fetches = 0;
  @override
  Future<CommunityPost?> fetchPost(String postId) {
    fetches++;
    if (fails) return Future.error(StateError('failed'));
    return pending?.future ?? Future.value();
  }

  @override
  Stream<List<CommunityComment>> watchComments(String postId) =>
      Stream.value([]);
  @override
  Stream<bool> watchPostLike(
          {required String postId, required String? userId}) =>
      Stream.value(false);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
