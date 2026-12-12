import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/models/app_notification.dart';
import 'package:luckez/models/community_comment.dart';
import 'package:luckez/models/community_liked_post.dart';
import 'package:luckez/models/community_my_comment.dart';
import 'package:luckez/models/community_post.dart';
import 'package:luckez/models/session_state.dart';
import 'package:luckez/navigation/community_navigation.dart';
import 'package:luckez/pages/community_page.dart';
import 'package:luckez/pages/community_post_detail_page.dart';
import 'package:luckez/pages/community_post_editor_page.dart';
import 'package:luckez/pages/liked_posts_page.dart';
import 'package:luckez/pages/my_comments_page.dart';
import 'package:luckez/pages/my_posts_page.dart';
import 'package:luckez/pages/notification_page.dart';
import 'package:luckez/repositories/community_repository.dart';
import 'package:luckez/repositories/notification_repository.dart';
import '../support/community_test_session.dart';

CommunityPost _post() => CommunityPost(
      id: 'post',
      title: 'Activity post',
      content: 'Content',
      authorId: 'other',
      authorName: 'Author',
      commentCount: 0,
      likeCount: 0,
      createdAt: DateTime(2026, 1, 1),
    );

void main() {
  for (final result in ['success', 'missing', 'failure']) {
    testWidgets('Shared post navigation blocks duplicate fetches: $result',
        (tester) async {
      final session = communitySession();
      final repository = _Repository()..fetch = Completer<CommunityPost?>();
      await tester.pumpWidget(MaterialApp(
          home: Builder(
              builder: (context) => Scaffold(
                    body: TextButton(
                        onPressed: () {
                          for (var i = 0; i < 2; i++) {
                            CommunityNavigation.openPost(context,
                                session: session,
                                repository: repository,
                                onLoginRequired: () {},
                                postId: 'post');
                          }
                        },
                        child: const Text('Open')),
                  ))));
      await tester.tap(find.text('Open'));
      await tester.pump();
      expect(repository.fetches, 1);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      if (result == 'failure') {
        repository.fetch!.completeError(StateError('failure'));
      } else {
        repository.fetch!.complete(result == 'success' ? _post() : null);
      }
      await tester.pumpAndSettle();
      if (result == 'success') {
        expect(find.byType(CommunityPostDetailPage), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Open'), findsOneWidget);
      } else {
        expect(
            find.text(result == 'failure' ? '게시글을 불러오지 못했어요' : '게시글을 찾을 수 없어요'),
            findsOneWidget);
        expect(find.byType(CommunityPostDetailPage), findsNothing);
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final cancel in [false, true]) {
    testWidgets(
        'Late fetch cannot navigate after cancel or session change: $cancel',
        (tester) async {
      final session = communitySession();
      final repository = _Repository()..fetch = Completer<CommunityPost?>();
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(MaterialApp(
        navigatorKey: navigator,
        home: Builder(
            builder: (context) => Scaffold(
                    body: TextButton(
                  onPressed: () => CommunityNavigation.openPost(context,
                      session: session,
                      repository: repository,
                      onLoginRequired: () {},
                      postId: 'post'),
                  child: const Text('Open'),
                ))),
      ));
      await tester.tap(find.text('Open'));
      await tester.pump();
      if (cancel) {
        await navigator.currentState!.maybePop();
        await tester.pumpAndSettle();
      } else {
        session.value = const SessionState(userId: 'another');
        await tester.pump();
      }
      repository.fetch!.complete(_post());
      await tester.pumpAndSettle();
      expect(find.byType(CommunityPostDetailPage), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Open'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
      'Detail observes live role and name without recreating comment streams',
      (tester) async {
    final session = communitySession();
    final repository = _Repository();
    await tester.pumpWidget(MaterialApp(
        home: CommunityPostDetailPage(
      session: session,
      post: _post(),
      communityRepository: repository,
      onLoginRequired: () {},
    )));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.delete_outline), findsNothing);
    session.value = const SessionState(
        userId: 'user', displayName: 'Renamed', role: 'admin');
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.delete_outline), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
    expect(repository.commentWatches, 1);
    expect(repository.likeWatches, 1);
    await tester.enterText(find.byType(TextField), 'Comment');
    await tester.pump();
    await tester.tap(find.text('등록'));
    await tester.pumpAndSettle();
    expect(repository.lastCommentName, 'Renamed');
    session.value = const SessionState();
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.delete_outline), findsNothing);
    expect(find.text('로그인하고 댓글 쓰기'), findsOneWidget);
    expect(repository.commentWatches, 1);
    expect(repository.likeWatches, 2);
  });

  testWidgets(
      'List retains subscriptions after name changes and creates posts with latest name',
      (tester) async {
    final session = communitySession();
    final repository = _Repository();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: CommunityPage(
      session: session,
      onLoginRequired: () {},
      bottomBarExtent: 76,
      communityRepository: repository,
    ))));
    await tester.pumpAndSettle();
    session.value = const SessionState(userId: 'user', displayName: 'Latest');
    await tester.pumpAndSettle();
    expect(repository.postWatches, 1);
    expect(repository.likeWatches, 1);
    await tester.tap(find.text('글쓰기'));
    await tester.pumpAndSettle();
    expect(find.byType(CommunityPostEditorPage), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'Title');
    await tester.enterText(find.byType(TextField).at(1), 'Body');
    await tester.tap(find.text('등록'));
    await tester.pumpAndSettle();
    expect(repository.lastPostName, 'Latest');
  });

  for (final activity in ['posts', 'comments', 'likes']) {
    testWidgets('$activity preserves subscriptions and hides old account data',
        (tester) async {
      final session = communitySession();
      final repository = _Repository();
      final page = switch (activity) {
        'posts' => MyPostsPage(
            userId: 'user',
            session: session,
            communityRepository: repository,
            onLoginRequired: () {}),
        'comments' => MyCommentsPage(
            userId: 'user',
            session: session,
            communityRepository: repository,
            onLoginRequired: () {}),
        _ => LikedPostsPage(
            userId: 'user',
            session: session,
            communityRepository: repository,
            onLoginRequired: () {}),
      };
      await tester.pumpWidget(MaterialApp(home: page));
      await tester.pumpAndSettle();
      expect(find.text('Activity post'), findsOneWidget);
      session.value =
          const SessionState(userId: 'user', displayName: 'Renamed');
      await tester.pumpAndSettle();
      expect(repository.activityWatches, 1);
      session.value = const SessionState(userId: 'other-user');
      await tester.pumpAndSettle();
      expect(find.text('Activity post'), findsNothing);
      expect(find.text('다른 계정으로 변경됐어요'), findsOneWidget);
      session.value = const SessionState(userId: 'user');
      await tester.pumpAndSettle();
      expect(find.text('Activity post'), findsOneWidget);
      expect(repository.activityWatches, 2);
      await tester.tap(find.text('Activity post'));
      await tester.pumpAndSettle();
      expect(find.byType(CommunityPostDetailPage), findsOneWidget);
      expect(repository.fetches, activity == 'posts' ? 0 : 1);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Logout during activity fetch closes only its loading route',
      (tester) async {
    final session = communitySession();
    final repository = _Repository()..fetch = Completer<CommunityPost?>();
    await tester.pumpWidget(MaterialApp(
        home: LikedPostsPage(
      userId: 'user',
      session: session,
      communityRepository: repository,
      onLoginRequired: () {},
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Activity post'));
    await tester.pump();
    session.value = const SessionState();
    await tester.pump();
    repository.fetch!.complete(_post());
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(CommunityPostDetailPage), findsNothing);
    expect(find.text('로그인이 필요해요'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Post creation rejects an editor opened by a previous account',
      (tester) async {
    final session = communitySession();
    final repository = _Repository();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: CommunityPage(
      session: session,
      onLoginRequired: () {},
      bottomBarExtent: 76,
      communityRepository: repository,
    ))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('글쓰기'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Title');
    await tester.enterText(find.byType(TextField).at(1), 'Body');
    session.value =
        const SessionState(userId: 'another', displayName: 'Another');
    await tester.tap(find.text('등록'));
    await tester.pumpAndSettle();
    expect(repository.lastPostName, isNull);
    expect(find.text('등록에 실패했어요'), findsOneWidget);
    expect(find.byType(CommunityPostEditorPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Notification uses shared navigation and hides data after logout',
      (tester) async {
    final session = communitySession();
    final notifications = _Notifications();
    final repository = _Repository();
    await tester.pumpWidget(MaterialApp(
        home: NotificationPage(
      userId: 'user',
      session: session,
      notificationRepository: notifications,
      communityRepository: repository,
      onLoginRequired: () {},
      onSavedNumberNotificationPressed: () {},
    )));
    await tester.pumpAndSettle();
    session.value = const SessionState(userId: 'user', displayName: 'Renamed');
    await tester.pumpAndSettle();
    expect(notifications.watches, 1);
    await tester.tap(find.text('Post notification'));
    await tester.pumpAndSettle();
    expect(repository.fetches, 1);
    expect(find.byType(CommunityPostDetailPage), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    session.value = const SessionState();
    await tester.pumpAndSettle();
    expect(find.text('Post notification'), findsNothing);
    expect(find.text('로그인이 필요해요'), findsOneWidget);
  });
}

class _Repository implements CommunityRepository {
  Completer<CommunityPost?>? fetch;
  int fetches = 0;
  int postWatches = 0;
  int likeWatches = 0;
  int commentWatches = 0;
  int activityWatches = 0;
  String? lastCommentName;
  String? lastPostName;

  @override
  Future<CommunityPost?> fetchPost(String id) {
    fetches++;
    return fetch?.future ?? Future.value(_post());
  }

  @override
  Stream<List<CommunityPost>> watchPosts() {
    postWatches++;
    return Stream.value([_post()]);
  }

  @override
  Stream<bool> watchPostLike(
      {required String postId, required String? userId}) {
    likeWatches++;
    return Stream.value(false);
  }

  @override
  Stream<List<CommunityComment>> watchComments(String id) {
    commentWatches++;
    return Stream.value([]);
  }

  @override
  Future<void> createComment(
      {required String postId,
      required String content,
      required String authorId,
      required String authorName}) async {
    lastCommentName = authorName;
  }

  @override
  Future<void> createPost(
      {required String title,
      required String content,
      required String authorId,
      required String authorName}) async {
    lastPostName = authorName;
  }

  @override
  Stream<List<CommunityPost>> watchMyPosts(String id) {
    activityWatches++;
    return Stream.value([_post()]);
  }

  @override
  Stream<List<CommunityMyComment>> watchMyComments(String id) {
    activityWatches++;
    return Stream.value([
      CommunityMyComment(
          commentId: 'comment',
          postId: 'post',
          postTitle: 'Activity post',
          content: 'My comment',
          createdAt: DateTime(2026, 1, 1))
    ]);
  }

  @override
  Stream<List<CommunityLikedPost>> watchMyLikedPosts(String id) {
    activityWatches++;
    return Stream.value([
      CommunityLikedPost(
          postId: 'post',
          title: 'Activity post',
          authorName: 'Author',
          likedAt: DateTime(2026, 1, 1))
    ]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Notifications implements NotificationRepository {
  int watches = 0;
  @override
  Stream<List<AppNotification>> watchNotifications(String id,
      {int limit = 50}) {
    watches++;
    return Stream.value([
      AppNotification(
          id: 'notice',
          type: AppNotificationType.postLike,
          title: 'Post notification',
          message: 'Message',
          createdAt: DateTime(2026, 1, 1),
          isRead: true,
          targetType: AppNotificationTargetType.communityPost,
          targetId: 'post')
    ]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
