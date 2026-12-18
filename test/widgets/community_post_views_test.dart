import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/models/community_comment.dart';
import 'package:luckez/models/community_post.dart';
import 'package:luckez/models/session_state.dart';
import 'package:luckez/pages/community_post_detail_page.dart';
import 'package:luckez/repositories/community_repository.dart';

import '../support/community_test_session.dart';

void main() {
  late _Repository repository;
  late ValueNotifier<SessionState> session;

  CommunityPost post({String id = 'post', bool deleted = false}) =>
      CommunityPost(
        id: id,
        title: '제목',
        content: '본문',
        authorId: 'author',
        authorName: '작성자',
        commentCount: 0,
        likeCount: 0,
        viewCount: 15,
        createdAt: DateTime(2026, 12, 18),
        deletedAt: deleted ? DateTime(2026, 12, 18) : null,
      );

  Widget detail({String id = 'post', bool deleted = false}) =>
      CommunityPostDetailPage(
        post: post(id: id, deleted: deleted),
        session: session,
        onLoginRequired: () {},
        communityRepository: repository,
      );

  setUp(() {
    repository = _Repository();
    session = communitySession();
  });

  testWidgets('상세 진입은 한 번 집계하고 부모 리빌드와 계정 변경은 재집계하지 않는다', (tester) async {
    await tester.pumpWidget(MaterialApp(home: detail()));
    await tester.pumpAndSettle();
    expect(repository.views, ['post']);
    expect(find.text('조회 16'), findsOneWidget);
    await tester.pumpWidget(MaterialApp(home: detail()));
    session.value = const SessionState(userId: 'another');
    await tester.pumpAndSettle();
    expect(repository.views, ['post']);
  });

  testWidgets('비로그인 방문자도 집계한다', (tester) async {
    session.value = const SessionState();
    await tester.pumpWidget(MaterialApp(home: detail()));
    await tester.pumpAndSettle();
    expect(repository.views, ['post']);
  });

  testWidgets('작성자의 자기 글 조회는 제외하고 계정 변경으로 재집계하지 않는다', (tester) async {
    session.value = const SessionState(userId: 'author');
    await tester.pumpWidget(MaterialApp(home: detail()));
    session.value = const SessionState();
    await tester.pumpAndSettle();
    expect(repository.views, isEmpty);
    expect(find.text('조회 15'), findsOneWidget);
  });

  testWidgets('삭제된 글은 집계하지 않는다', (tester) async {
    await tester.pumpWidget(MaterialApp(home: detail(deleted: true)));
    await tester.pumpAndSettle();
    expect(repository.views, isEmpty);
  });

  testWidgets('뒤로 나갔다가 다시 진입하면 증가하고 다른 화면에서 복귀하면 증가하지 않는다', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => detail())),
                    child: const Text('열기'))))));
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
    expect(repository.views, ['post']);
    final navigator =
        tester.state<NavigatorState>(find.byType(Navigator).first);
    unawaited(navigator.push(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('다른 화면')))));
    await tester.pumpAndSettle();
    navigator.pop();
    await tester.pumpAndSettle();
    expect(repository.views, ['post']);
    navigator.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
    expect(repository.views, ['post', 'post']);
  });

  testWidgets('다른 게시글로 교체되면 새 글을 한 번 집계한다', (tester) async {
    await tester.pumpWidget(MaterialApp(home: detail()));
    await tester.pumpAndSettle();
    await tester.pumpWidget(MaterialApp(home: detail(id: 'other')));
    await tester.pumpAndSettle();
    expect(repository.views, ['post', 'other']);
  });

  testWidgets('저장 실패는 본문 표시를 막지 않고 리빌드로 재시도하지 않는다', (tester) async {
    repository.error = StateError('집계 실패');
    await tester.pumpWidget(MaterialApp(home: detail()));
    await tester.pumpAndSettle();
    expect(find.text('본문'), findsOneWidget);
    expect(find.text('조회 15'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(MaterialApp(home: detail()));
    await tester.pumpAndSettle();
    expect(repository.views, ['post']);
  });

  testWidgets('저장 대기 중 리빌드도 중복 요청하지 않고 화면 종료 후 완료되어도 안전하다', (tester) async {
    final pending = Completer<void>();
    repository.pending = pending;
    await tester.pumpWidget(MaterialApp(home: detail()));
    await tester.pumpWidget(MaterialApp(home: detail()));
    expect(repository.views, ['post']);
    await tester.pumpWidget(const SizedBox());
    pending.complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('조회수는 저장 성공 후에만 표시를 증가시킨다', (tester) async {
    final pending = Completer<void>();
    repository.pending = pending;
    await tester.pumpWidget(MaterialApp(home: detail()));
    expect(find.text('조회 15'), findsOneWidget);
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.text('조회 16'), findsOneWidget);
    await tester.pumpWidget(MaterialApp(home: detail()));
    await tester.pumpAndSettle();
    expect(find.text('조회 16'), findsOneWidget);
  });

  testWidgets('이전 게시글의 늦은 저장 완료는 새 글의 조회수에 더하지 않는다', (tester) async {
    final pending = Completer<void>();
    repository.pending = pending;
    await tester.pumpWidget(MaterialApp(home: detail()));
    await tester.pumpWidget(MaterialApp(home: detail(id: 'other')));
    pending.complete();
    await tester.pumpAndSettle();
    expect(repository.views, ['post', 'other']);
    expect(find.text('조회 16'), findsOneWidget);
    expect(find.text('조회 17'), findsNothing);
  });
}

class _Repository implements CommunityRepository {
  final views = <String>[];
  Object? error;
  Completer<void>? pending;

  @override
  Future<void> incrementPostViewCount(String postId) async {
    views.add(postId);
    if (error case final failure?) throw failure;
    await pending?.future;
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
