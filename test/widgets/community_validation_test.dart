import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/community_test_session.dart';
import 'package:luckez/models/community_comment.dart';
import 'package:luckez/models/community_post.dart';
import 'package:luckez/pages/community_post_detail_page.dart';
import 'package:luckez/pages/community_post_editor_page.dart';
import 'package:luckez/repositories/community_repository.dart';

void main() {
  for (final values in [
    (' ', ' ', '제목을 입력해주세요'),
    ('Title', '\n ', '내용을 입력해주세요'),
  ]) {
    testWidgets('Post editor preserves validation message: ${values.$3}',
        (tester) async {
      var calls = 0;
      await tester.pumpWidget(MaterialApp(home: CommunityPostEditorPage(
        onSubmit: ({required title, required content}) async {
          calls++;
        },
      )));
      await tester.enterText(find.byType(TextField).at(0), values.$1);
      await tester.enterText(find.byType(TextField).at(1), values.$2);
      await tester.tap(find.text('등록'));
      await tester.pumpAndSettle();
      expect(find.text(values.$3), findsOneWidget);
      expect(calls, 0);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Post editor still submits trimmed valid values', (tester) async {
    (String, String)? submitted;
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () =>
                        Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => CommunityPostEditorPage(
                        onSubmit: ({required title, required content}) async {
                          submitted = (title, content);
                        },
                      ),
                    )),
                    child: const Text('Open'),
                  ),
                ))));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), ' Title ');
    await tester.enterText(find.byType(TextField).at(1), ' Content ');
    await tester.tap(find.text('등록'));
    await tester.pumpAndSettle();
    expect(submitted, ('Title', 'Content'));
    expect(find.text('Open'), findsOneWidget);
  });

  Widget detail(_Repository repository, {String? userId, bool admin = false}) =>
      MaterialApp(
          home: CommunityPostDetailPage(
        post: CommunityPost(
          id: 'post',
          title: 'Title',
          content: 'Content',
          authorId: 'author',
          authorName: 'Author',
          commentCount: 1,
          likeCount: 0,
          createdAt: DateTime(2026, 1, 1),
        ),
        session: communitySession(
            userId: userId, displayName: 'User', isAdmin: admin),
        onLoginRequired: () => repository.loginRequests++,
        communityRepository: repository,
      ));

  testWidgets('Guest like requests login without changing displayed count',
      (tester) async {
    final repository = _Repository();
    await tester.pumpWidget(detail(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.text('좋아요 0'));
    await tester.pumpAndSettle();
    expect(repository.loginRequests, 1);
    expect(repository.likeWrites, 0);
    expect(find.text('좋아요 0'), findsOneWidget);
  });

  testWidgets('Guest cannot see edit or delete even with stale admin flag',
      (tester) async {
    await tester.pumpWidget(detail(_Repository(), admin: true));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
    expect(find.byIcon(Icons.delete_outline), findsNothing);
    await tester.tap(find.byTooltip('댓글 메뉴'));
    await tester.pumpAndSettle();
    expect(find.text('수정'), findsNothing);
    expect(find.text('삭제'), findsNothing);
    expect(find.text('신고'), findsOneWidget);
  });

  for (final comment in [false, true]) {
    testWidgets(
        'Deletion rechecks permission after confirmation: comment $comment',
        (tester) async {
      final repository = _Repository();
      await tester.pumpWidget(detail(repository, userId: 'author'));
      await tester.pumpAndSettle();
      if (comment) {
        await tester.tap(find.byTooltip('댓글 메뉴'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('삭제'));
      } else {
        await tester.tap(find.byIcon(Icons.delete_outline));
      }
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.pumpWidget(detail(repository, userId: 'other'));
      await tester.pump();
      await tester.tap(find.widgetWithText(TextButton, '삭제'));
      await tester.pumpAndSettle();
      expect(repository.deletions, 0);
      expect(find.byType(CommunityPostDetailPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Whitespace comment cannot be submitted or used as an edit',
      (tester) async {
    final repository = _Repository();
    await tester.pumpWidget(detail(repository, userId: 'author'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), ' \n ');
    await tester.pump();
    expect(tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNull);
    await tester.tap(find.byTooltip('댓글 메뉴'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('수정'));
    await tester.pumpAndSettle();
    final editor = find.descendant(
        of: find.byType(AlertDialog), matching: find.byType(TextField));
    await tester.enterText(editor, ' \n ');
    await tester.tap(find.widgetWithText(TextButton, '수정'));
    await tester.pumpAndSettle();
    expect(repository.commentUpdates, 0);
    expect(tester.takeException(), isNull);
  });
}

class _Repository implements CommunityRepository {
  int loginRequests = 0;
  int likeWrites = 0;
  int commentUpdates = 0;
  int deletions = 0;

  @override
  Future<void> deletePost(String postId) async {
    deletions++;
  }

  @override
  Future<void> deleteComment(
      {required String postId, required String commentId}) async {
    deletions++;
  }

  @override
  Stream<bool> watchPostLike(
          {required String postId, required String? userId}) =>
      Stream.value(false);

  @override
  Stream<List<CommunityComment>> watchComments(String postId) => Stream.value([
        CommunityComment(
            id: 'comment',
            content: 'Comment',
            authorId: 'author',
            authorName: 'Author',
            createdAt: DateTime(2026, 1, 1)),
      ]);

  @override
  Future<void> togglePostLike(
      {required String postId,
      required String userId,
      required String userName}) async {
    likeWrites++;
  }

  @override
  Future<void> updateComment(
      {required String postId,
      required String commentId,
      required String content,
      required String authorId}) async {
    commentUpdates++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
