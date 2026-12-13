import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/models/community_liked_post.dart';
import 'package:luckez/models/community_my_comment.dart';
import 'package:luckez/models/community_post.dart';
import 'package:luckez/models/session_state.dart';
import 'package:luckez/services/community_date_formatter.dart';
import 'package:luckez/widgets/community/activity_cards.dart';
import 'package:luckez/widgets/community/activity_list_states.dart';
import 'package:luckez/widgets/community/my_activity_list_page.dart';
import '../support/community_test_session.dart';

Widget _page(_Source source, ValueNotifier<SessionState> session,
        {String ownerId = 'user'}) =>
    MaterialApp(
      home: MyActivityListPage<String>(
        ownerId: ownerId,
        session: session,
        source: source,
        watchItems: (id) => source.watch(id),
        title: 'Activity',
        errorMessage: 'Load error',
        emptyMessage: 'Empty',
        emptyIcon: Icons.article_outlined,
        itemBuilder: (_, item) => SizedBox(height: 60, child: Text(item)),
      ),
    );

void main() {
  test('Activity date format remains zero-padded and date-only', () {
    expect(CommunityDateFormatter.date(DateTime(2026, 1, 2, 12, 30)),
        '2026.01.02');
  });

  testWidgets('Shared list renders waiting, empty, error and recovered data',
      (tester) async {
    final source = _Source();
    addTearDown(source.dispose);
    await tester.pumpWidget(_page(source, communitySession()));
    expect(find.byType(ActivitySkeletonList), findsOneWidget);
    source.emit([]);
    await tester.pump();
    expect(find.text('Empty'), findsOneWidget);
    source.streams.last.addError(StateError('failed'));
    await tester.pumpAndSettle();
    expect(find.text('Load error'), findsOneWidget);
    source.emit(['Recovered']);
    await tester.pumpAndSettle();
    expect(find.text('Recovered'), findsOneWidget);
    expect(source.watches, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Metadata and rebuilt callbacks retain subscription and scroll',
      (tester) async {
    final source = _Source();
    final session = communitySession();
    addTearDown(source.dispose);
    await tester.pumpWidget(_page(source, session));
    source.emit(List.generate(30, (i) => 'Item $i'));
    await tester.pumpAndSettle();
    final position =
        tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    position.jumpTo(200);
    await tester.pumpAndSettle();
    session.value =
        const SessionState(userId: 'user', displayName: 'New', role: 'admin');
    await tester.pumpWidget(_page(source, session));
    await tester.pumpAndSettle();
    expect(source.watches, 1);
    expect(source.listens, 1);
    expect(position.pixels, 200);
    await tester.pumpWidget(const SizedBox());
    expect(source.cancels, 1);
    session.value = const SessionState(userId: 'another');
    expect(source.watches, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Source replacement cancels old stream and drops old snapshots',
      (tester) async {
    final first = _Source();
    final second = _Source();
    final session = communitySession();
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    await tester.pumpWidget(_page(first, session));
    first.emit(['Old item']);
    await tester.pump();
    await tester.pumpWidget(_page(second, session));
    expect(find.text('Old item'), findsNothing);
    expect(find.byType(ActivitySkeletonList), findsOneWidget);
    first.emit(['Late old item']);
    second.emit(['New item']);
    await tester.pump();
    expect(find.text('Late old item'), findsNothing);
    expect(find.text('New item'), findsOneWidget);
    expect(first.cancels, 1);
    expect(second.listens, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Owner replacement never retains the previous owner list',
      (tester) async {
    final source = _Source();
    final session = communitySession();
    addTearDown(source.dispose);
    await tester.pumpWidget(_page(source, session));
    source.emit(['Private old item']);
    await tester.pump();
    session.value = const SessionState(userId: 'another');
    await tester.pumpWidget(_page(source, session, ownerId: 'another'));
    expect(find.text('Private old item'), findsNothing);
    expect(find.byType(ActivitySkeletonList), findsOneWidget);
    source.emit(['Other owner item']);
    await tester.pump();
    expect(find.text('Other owner item'), findsOneWidget);
    expect(source.owners, ['user', 'another']);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'Session replacement detaches old notifier and binds only active owner',
      (tester) async {
    final source = _Source();
    final first = communitySession();
    final second = communitySession(userId: null);
    addTearDown(source.dispose);
    await tester.pumpWidget(_page(source, first));
    source.emit(['Old item']);
    await tester.pump();
    await tester.pumpWidget(_page(source, second));
    expect(find.text('로그인이 필요해요'), findsOneWidget);
    expect(source.watches, 1);
    expect(source.cancels, 1);
    first.value = const SessionState(userId: 'another');
    await tester.pump();
    expect(source.watches, 1);
    second.value = const SessionState(userId: 'user');
    await tester.pump();
    expect(source.watches, 2);
    source.emit(['Returned']);
    await tester.pump();
    expect(find.text('Returned'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Inactive initial owner never starts a data stream',
      (tester) async {
    final source = _Source();
    final session = communitySession(userId: 'another');
    addTearDown(source.dispose);
    await tester.pumpWidget(_page(source, session));
    expect(source.watches, 0);
    expect(find.text('다른 계정으로 변경됐어요'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Rapid sign out and return uses a fresh stream without old data',
      (tester) async {
    final source = _Source();
    final session = communitySession();
    addTearDown(source.dispose);
    await tester.pumpWidget(_page(source, session));
    source.emit(['Old item']);
    await tester.pump();
    session.value = const SessionState();
    session.value = const SessionState(userId: 'user');
    await tester.pump();
    expect(find.text('Old item'), findsNothing);
    expect(source.watches, 2);
    source.emit(['Fresh item']);
    await tester.pump();
    expect(find.text('Fresh item'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  for (final width in [320.0, 1024.0]) {
    testWidgets('Activity cards preserve content and fit width $width',
        (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final date = DateTime(2026, 1, 2);
      var taps = 0;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
            width: 480,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                MyPostActivityCard(
                    post: CommunityPost(
                        id: 'post',
                        title: '',
                        content: 'Post body',
                        authorId: 'author',
                        authorName: 'Author',
                        createdAt: date,
                        likeCount: 3,
                        commentCount: 2),
                    onTap: () => taps++),
                MyCommentActivityCard(
                    comment: CommunityMyComment(
                        commentId: 'comment',
                        postId: 'post',
                        postTitle: 'Comment post',
                        content: 'My comment',
                        createdAt: date),
                    onTap: () => taps++),
                LikedPostActivityCard(
                    likedPost: CommunityLikedPost(
                        postId: 'liked',
                        title: 'Liked post',
                        authorName: 'Author',
                        likedAt: date),
                    onTap: () => taps++),
              ],
            )),
      ))));
      expect(find.text('제목 없음'), findsOneWidget);
      expect(find.text('Post body'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('2026.01.02 작성'), findsOneWidget);
      expect(find.text('Author · 2026.01.02 좋아요'), findsOneWidget);
      for (final text in ['제목 없음', 'Comment post', 'Liked post']) {
        await tester.tap(find.text(text));
      }
      expect(taps, 3);
      expect(tester.takeException(), isNull);
    });
  }
}

class _Source {
  final streams = <StreamController<List<String>>>[];
  final owners = <String>[];
  int watches = 0;
  int listens = 0;
  int cancels = 0;

  Stream<List<String>> watch(String owner) {
    watches++;
    owners.add(owner);
    final controller = StreamController<List<String>>(
      onListen: () => listens++,
      onCancel: () => cancels++,
    );
    streams.add(controller);
    return controller.stream;
  }

  void emit(List<String> items) => streams.last.add(items);

  Future<void> dispose() async {
    for (final stream in streams) {
      await stream.close();
    }
  }
}
