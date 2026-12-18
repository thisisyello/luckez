import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/models/community_post.dart';
import 'package:luckez/models/community_report.dart';
import 'package:luckez/widgets/community/comment_edit_dialog.dart';
import 'package:luckez/widgets/community/comment_input.dart';
import 'package:luckez/widgets/community/comment_section.dart';
import 'package:luckez/widgets/community/community_report_dialog.dart';
import 'package:luckez/widgets/community/delete_confirmation_dialog.dart';
import 'package:luckez/widgets/community/post_content_card.dart';

Widget host(Widget child) => MaterialApp(
      home: Scaffold(body: Center(child: SizedBox(width: 320, child: child))),
    );

Widget dialogHost<T>(Widget dialog, ValueChanged<T?> onClosed) => MaterialApp(
      home: Builder(
          builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    onClosed(await showDialog<T>(
                      context: context,
                      builder: (_) => dialog,
                    ));
                  },
                  child: const Text('Open'),
                ),
              )),
    );

void main() {
  testWidgets('Post card retains title fallback, metadata and like callback',
      (tester) async {
    bool? wasLiked;
    await tester.pumpWidget(host(PostContentCard(
      post: CommunityPost(
        id: 'post',
        title: '',
        content: 'Content',
        authorId: 'author',
        authorName: 'Author',
        commentCount: 0,
        likeCount: 3,
        createdAt: DateTime(2026, 1, 1),
      ),
      formattedDate: '2026.01.01 12:00',
      isLikedStream: Stream.value(true),
      likeCount: 3,
      viewCount: 15,
      onToggleLike: (value) async {
        wasLiked = value;
      },
    )));
    await tester.pumpAndSettle();
    expect(find.text('제목 없음'), findsOneWidget);
    expect(find.text('Content'), findsOneWidget);
    expect(find.text('Author'), findsOneWidget);
    expect(find.text('2026.01.01 12:00'), findsOneWidget);
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    expect(find.text('조회 15'), findsOneWidget);
    await tester.tap(find.text('좋아요 3'));
    expect(wasLiked, isTrue);
  });

  testWidgets('Comment input keeps focus through edits and forwards submit',
      (tester) async {
    final controller = TextEditingController();
    var calls = 0;
    await tester.pumpWidget(host(CommentInput(
      controller: controller,
      isLoggedIn: true,
      isSubmitting: false,
      onLoginRequired: () {},
      onSubmit: () => calls++,
    )));
    expect(tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNull);
    await tester.tap(find.byType(TextField));
    for (final text in ['h', 'he', 'hello']) {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump();
      expect(FocusManager.instance.primaryFocus?.hasFocus, isTrue);
      expect(controller.text, text);
    }
    await tester.tap(find.text('등록'));
    expect(calls, 1);
    controller.clear();
    await tester.pump();
    expect(tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNull);
    await tester.pumpWidget(const SizedBox());
    expect(controller.text, isEmpty);
    controller.dispose();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Comment input switches listeners without owning controllers',
      (tester) async {
    final first = _TestTextController();
    final second = _TestTextController(text: 'Replacement');
    Widget input(TextEditingController controller) => host(CommentInput(
          controller: controller,
          isLoggedIn: true,
          isSubmitting: false,
          onLoginRequired: () {},
          onSubmit: () {},
        ));
    await tester.pumpWidget(input(first));
    await tester.pumpWidget(input(second));
    expect(first.hasActiveListeners, isFalse);
    expect(second.hasActiveListeners, isTrue);
    first.dispose();
    await tester.enterText(find.byType(TextField), 'Updated');
    await tester.pump();
    expect(second.text, 'Updated');
    await tester.pumpWidget(const SizedBox());
    expect(second.hasActiveListeners, isFalse);
    second.dispose();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Guest comment input requests login instead of showing a field',
      (tester) async {
    final controller = TextEditingController();
    var requests = 0;
    await tester.pumpWidget(host(CommentInput(
      controller: controller,
      isLoggedIn: false,
      isSubmitting: false,
      onLoginRequired: () => requests++,
      onSubmit: () {},
    )));
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('로그인하고 댓글 쓰기'));
    expect(requests, 1);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });

  testWidgets('Comment section retains count and empty state', (tester) async {
    await tester.pumpWidget(host(const CommentSection(
      count: 0,
      child: CommentStateMessage(
        icon: Icons.mode_comment_outlined,
        message: '아직 댓글이 없어요',
      ),
    )));
    expect(find.text('댓글 0개'), findsOneWidget);
    expect(find.text('아직 댓글이 없어요'), findsOneWidget);
    await tester.pumpWidget(host(const CommentSectionSkeleton()));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Comment edit dialog returns trimmed content and reopens safely',
      (tester) async {
    String? result;
    await tester.pumpWidget(dialogHost<String>(
      const CommentEditDialog(initialContent: 'Original'),
      (value) => result = value,
    ));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Original');
    await tester.enterText(find.byType(TextField), ' Updated ');
    await tester.tap(find.text('수정'));
    await tester.pumpAndSettle();
    expect(result, 'Updated');
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Report dialog retains fixed width, warning and selection result',
      (tester) async {
    CommunityReportDialogResult? result;
    await tester.pumpWidget(dialogHost<CommunityReportDialogResult>(
      const CommunityReportDialog(),
      (value) => result = value,
    ));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final width = tester.getSize(find.byType(AlertDialog)).width;
    expect(find.text('허위 신고나 남용은 서비스 이용에 제한이 있을 수 있어요.'), findsOneWidget);
    await tester
        .tap(find.byType(DropdownButtonFormField<CommunityReportReason>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('기타').last);
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byType(TextField), List.filled(20, 'Description ').join());
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(AlertDialog)).width, width);
    await tester.tap(find.text('신고'));
    await tester.pumpAndSettle();
    expect(result?.reason, CommunityReportReason.etc);
    expect(result?.description, contains('Description'));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(tester.takeException(), isNull);
  });

  for (final confirm in [false, true]) {
    testWidgets('Delete confirmation returns $confirm', (tester) async {
      bool? result;
      await tester.pumpWidget(dialogHost<bool>(
        const DeleteConfirmationDialog(
          title: '댓글을 삭제할까요?',
          message: '삭제한 댓글은 목록에서 보이지 않아요.',
        ),
        (value) => result = value,
      ));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('댓글을 삭제할까요?'), findsOneWidget);
      await tester.tap(find.text(confirm ? '삭제' : '취소'));
      await tester.pumpAndSettle();
      expect(result, confirm);
      expect(tester.takeException(), isNull);
    });
  }
}

class _TestTextController extends TextEditingController {
  _TestTextController({super.text});

  bool get hasActiveListeners => hasListeners;
}
