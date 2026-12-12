import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/community_test_session.dart';
import 'package:luckez/models/community_comment.dart';
import 'package:luckez/models/community_post.dart';
import 'package:luckez/pages/community_page.dart';
import 'package:luckez/pages/community_post_detail_page.dart';
import 'package:luckez/pages/community_post_editor_page.dart';
import 'package:luckez/repositories/community_repository.dart';
import 'package:luckez/widgets/community/comment_edit_dialog.dart';
import 'package:luckez/widgets/community/comment_input.dart';
import 'package:luckez/widgets/community/community_report_dialog.dart';
import 'package:luckez/widgets/community/delete_confirmation_dialog.dart';
import 'package:luckez/widgets/community/post_content_card.dart';

CommunityPost post({String id = 'post', int likes = 0}) => CommunityPost(
      id: id,
      title: 'Title',
      content: 'Content',
      authorId: 'author',
      authorName: 'Author',
      commentCount: 1,
      likeCount: likes,
      createdAt: DateTime(2026, 1, 1),
    );

Widget _detail(_Repository repository, {String id = 'post', int likes = 0}) =>
    MaterialApp(
        home: CommunityPostDetailPage(
      post: post(id: id, likes: likes),
      session: communitySession(
          userId: 'author', displayName: 'Author', isAdmin: false),
      onLoginRequired: () {},
      communityRepository: repository,
    ));

void main() {
  testWidgets('Detail like blocks duplicates, rolls back failure and retries',
      (tester) async {
    final repository = _Repository();
    final pending = repository.waitFor('like');
    await tester.pumpWidget(_detail(repository));
    await tester.pumpAndSettle();
    final callback = tester
        .widget<PostContentCard>(find.byType(PostContentCard))
        .onToggleLike;
    final request = callback(false);
    await callback(false);
    await tester.pump();
    expect(repository.calls['like'], 1);
    expect(find.text('좋아요 1'), findsOneWidget);
    pending.completeError(StateError('failure'));
    await request;
    await tester.pumpAndSettle();
    expect(find.text('좋아요 0'), findsOneWidget);
    expect(find.text('좋아요 처리에 실패했어요'), findsOneWidget);
    repository.pending.remove('like');
    await tester.tap(find.text('좋아요 0'));
    await tester.pumpAndSettle();
    expect(repository.calls['like'], 2);
    expect(find.text('좋아요 1'), findsOneWidget);
    expect(repository.likeWatches, 1);
    expect(repository.commentWatches, 1);
  });

  testWidgets('Comment failure retains input and retry clears only sent text',
      (tester) async {
    final repository = _Repository();
    final pending = repository.waitFor('comment');
    await tester.pumpWidget(_detail(repository));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'First draft');
    await tester.pump();
    final callback =
        tester.widget<CommentInput>(find.byType(CommentInput)).onSubmit;
    callback();
    callback();
    await tester.pump();
    expect(repository.calls['comment'], 1);
    pending.completeError(StateError('failure'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'First draft');
    repository.pending.remove('comment');
    await tester.tap(find.text('등록'));
    await tester.pumpAndSettle();
    expect(repository.calls['comment'], 2);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty);
  });

  testWidgets(
      'Comment success does not erase the next draft typed while waiting',
      (tester) async {
    final repository = _Repository();
    final pending = repository.waitFor('comment');
    await tester.pumpWidget(_detail(repository));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Sent comment');
    await tester.pump();
    await tester.tap(find.text('등록'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Next draft');
    pending.complete();
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Next draft');
  });

  testWidgets('Comment completion after disposal never touches the controller',
      (tester) async {
    final repository = _Repository();
    final pending = repository.waitFor('comment');
    await tester.pumpWidget(_detail(repository));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Comment');
    await tester.pump();
    await tester.tap(find.text('등록'));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    pending.complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Late operations cannot overwrite a different post or its draft',
      (tester) async {
    final repository = _Repository();
    final like = repository.waitFor('like');
    final comment = repository.waitFor('comment');
    await tester.pumpWidget(_detail(repository));
    await tester.pumpAndSettle();
    final likeRequest = tester
        .widget<PostContentCard>(find.byType(PostContentCard))
        .onToggleLike(false);
    await tester.enterText(find.byType(TextField), 'Old draft');
    await tester.pump();
    tester.widget<CommentInput>(find.byType(CommentInput)).onSubmit();
    await tester.pumpWidget(_detail(repository, id: 'new-post', likes: 7));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'New post draft');
    like.completeError(StateError('late failure'));
    comment.complete();
    await likeRequest;
    await tester.pumpAndSettle();
    expect(find.text('좋아요 7'), findsOneWidget);
    expect(find.text('좋아요 처리에 실패했어요'), findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'New post draft');
    expect(tester.takeException(), isNull);
  });

  for (final action in ['report', 'edit', 'delete']) {
    testWidgets(
        '$action dialog blocks duplicates, preserves failure and retries',
        (tester) async {
      var pending = Completer<void>();
      var calls = 0;
      Future<void> submit() {
        calls++;
        return pending.future;
      }

      final navigator = GlobalKey<NavigatorState>();
      Widget dialog() => switch (action) {
            'report' => CommunityReportDialog(onSubmit: (_) => submit()),
            'edit' => CommentEditDialog(
                initialContent: 'Original', onSubmit: (_) => submit()),
            _ => DeleteConfirmationDialog(
                title: 'Delete?', message: 'Confirm', onConfirm: submit),
          };
      await tester.pumpWidget(MaterialApp(
        navigatorKey: navigator,
        home: Builder(
            builder: (context) => Scaffold(
                    body: TextButton(
                  onPressed: () => showDialog<void>(
                      context: context, builder: (_) => dialog()),
                  child: const Text('Open'),
                ))),
      ));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      if (action != 'delete') {
        await tester.enterText(find.byType(TextField), 'Retained input');
      }
      final label =
          switch (action) { 'report' => '신고', 'edit' => '수정', _ => '삭제' };
      final callback = tester
          .widget<TextButton>(find.widgetWithText(TextButton, label))
          .onPressed!;
      callback();
      callback();
      await tester.pump();
      expect(calls, 1);
      expect(
          tester
              .widget<TextButton>(find.widgetWithText(TextButton, '취소'))
              .onPressed,
          isNull);
      await navigator.currentState!.maybePop();
      await tester.pump();
      expect(find.byType(AlertDialog), findsOneWidget);
      pending.completeError(StateError('failure'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      if (action != 'delete') {
        expect(
            tester.widget<TextField>(find.byType(TextField)).controller!.text,
            'Retained input');
      }
      expect(
          find.text(switch (action) {
            'report' => '신고 등록에 실패했어요',
            'edit' => '댓글 수정에 실패했어요',
            _ => '삭제에 실패했어요',
          }),
          findsOneWidget);
      pending = Completer<void>();
      await tester.tap(find.widgetWithText(TextButton, label));
      await tester.pump();
      expect(calls, 2);
      pending.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Post editor blocks duplicate callbacks and retains failed input',
      (tester) async {
    var calls = 0;
    var pending = Completer<void>();
    await tester.pumpWidget(MaterialApp(home: CommunityPostEditorPage(
      onSubmit: ({required title, required content}) {
        calls++;
        return pending.future;
      },
    )));
    await tester.enterText(find.byType(TextField).at(0), 'Title');
    await tester.enterText(find.byType(TextField).at(1), 'Body');
    final callback = tester
        .widget<TextButton>(find.widgetWithText(TextButton, '등록'))
        .onPressed!;
    callback();
    callback();
    await tester.pump();
    expect(calls, 1);
    expect(
        tester
            .widgetList<TextField>(find.byType(TextField))
            .every((field) => field.enabled == false),
        isTrue);
    pending.completeError(StateError('failure'));
    await tester.pumpAndSettle();
    expect(
        tester.widget<TextField>(find.byType(TextField).at(0)).controller!.text,
        'Title');
    expect(
        tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text,
        'Body');
    pending = Completer<void>();
    await tester.tap(find.text('등록'));
    await tester.pump();
    expect(calls, 2);
    await tester.pumpWidget(const SizedBox());
    pending.complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('List likes block duplicate writes and recover from failure',
      (tester) async {
    final repository = _Repository();
    final pending = repository.waitFor('like');
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: CommunityPage(
      session: communitySession(
          userId: 'author', displayName: 'Author', isAdmin: false),
      onLoginRequired: () {},
      bottomBarExtent: 76,
      communityRepository: repository,
    ))));
    await tester.pumpAndSettle();
    final likeTap = tester
        .widget<InkWell>(find
            .ancestor(
              of: find.byIcon(Icons.favorite_border),
              matching: find.byType(InkWell),
            )
            .first)
        .onTap!;
    likeTap();
    likeTap();
    await tester.pump();
    expect(repository.calls['like'], 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(repository.likeWatches, 1);
    pending.completeError(StateError('failure'));
    await tester.pumpAndSettle();
    expect(find.text('좋아요 처리에 실패했어요'), findsOneWidget);
    repository.pending.remove('like');
    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pumpAndSettle();
    expect(repository.calls['like'], 2);
    expect(repository.likeWatches, 1);
    expect(tester.takeException(), isNull);
  });
  for (final action in [
    'report',
    'edit',
    'delete',
    'post-delete',
    'post-edit'
  ]) {
    testWidgets('Page delegates $action once and permits retry after failure',
        (tester) async {
      final repository = _Repository();
      final pending = repository.waitFor(action);
      await tester.pumpWidget(MaterialApp(
          home: Builder(
              builder: (context) => Scaffold(
                    body: TextButton(
                      onPressed: () =>
                          Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) =>
                            (_detail(repository) as MaterialApp).home!,
                      )),
                      child: const Text('Open'),
                    ),
                  ))));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      if (action == 'report') {
        await tester.tap(find.byIcon(Icons.flag_outlined));
      } else if (action == 'post-delete') {
        await tester.tap(find.byIcon(Icons.delete_outline));
      } else if (action == 'post-edit') {
        await tester.tap(find.byIcon(Icons.edit_outlined));
      } else {
        await tester.tap(find.byTooltip('댓글 메뉴'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(action == 'edit' ? '수정' : '삭제'));
      }
      await tester.pumpAndSettle();
      if (action == 'post-edit') {
        await tester.enterText(find.byType(TextField).at(0), 'Updated title');
      } else if (action == 'report' || action == 'edit') {
        await tester.enterText(
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(TextField),
            ),
            'Retained input');
      }
      final label = switch (action) {
        'report' => '신고',
        'edit' || 'post-edit' => '수정',
        _ => '삭제',
      };
      final submit = find.widgetWithText(TextButton, label);
      final callback = tester.widget<TextButton>(submit).onPressed!;
      callback();
      callback();
      await tester.pump();
      expect(repository.calls[action], 1);
      pending.completeError(StateError('failure'));
      await tester.pumpAndSettle();
      expect(submit, findsOneWidget);
      expect(
          find.text(switch (action) {
            'report' => '신고 등록에 실패했어요',
            'edit' => '댓글 수정에 실패했어요',
            'post-edit' => '수정에 실패했어요',
            'post-delete' => '게시글 삭제에 실패했어요',
            _ => '댓글 삭제에 실패했어요',
          }),
          findsOneWidget);
      repository.pending.remove(action);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(repository.calls[action], 2);
      if (action == 'post-delete') {
        expect(find.byType(CommunityPostDetailPage), findsNothing);
        expect(find.text('Open'), findsOneWidget);
      } else {
        expect(find.byType(CommunityPostDetailPage), findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);
        if (action == 'post-edit') {
          expect(find.text('Updated title'), findsOneWidget);
        }
      }
      expect(tester.takeException(), isNull);
    });
  }
}

class _Repository implements CommunityRepository {
  final pending = <String, Completer<void>>{};
  final calls = <String, int>{};
  int likeWatches = 0;
  int commentWatches = 0;

  Completer<void> waitFor(String action) => pending[action] = Completer<void>();
  Future<void> write(String action) {
    calls.update(action, (value) => value + 1, ifAbsent: () => 1);
    return pending[action]?.future ?? Future.value();
  }

  @override
  Stream<List<CommunityPost>> watchPosts() => Stream.value([post()]);

  @override
  Stream<bool> watchPostLike(
      {required String postId, required String? userId}) {
    likeWatches++;
    return Stream.value(false);
  }

  @override
  Stream<List<CommunityComment>> watchComments(String postId) {
    commentWatches++;
    return Stream.value([
      CommunityComment(
          id: 'comment',
          content: 'Comment',
          authorId: 'author',
          authorName: 'Author',
          createdAt: DateTime(2026, 1, 1))
    ]);
  }

  @override
  Future<void> togglePostLike(
          {required String postId,
          required String userId,
          required String userName}) =>
      write('like');

  @override
  Future<void> createComment(
          {required String postId,
          required String content,
          required String authorId,
          required String authorName}) =>
      write('comment');

  @override
  Future<void> createReport(
          {required String targetType,
          required String targetId,
          required String postId,
          required String reporterId,
          required String reason,
          String? description}) =>
      write('report');

  @override
  Future<void> updateComment(
          {required String postId,
          required String commentId,
          required String content,
          required String authorId}) =>
      write('edit');

  @override
  Future<void> deleteComment(
          {required String postId, required String commentId}) =>
      write('delete');

  @override
  Future<void> deletePost(String postId) => write('post-delete');

  @override
  Future<void> updatePost(
          {required String postId,
          required String title,
          required String content}) =>
      write('post-edit');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
