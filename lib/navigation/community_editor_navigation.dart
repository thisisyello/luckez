import 'package:flutter/material.dart';
import 'package:luckez/models/community_post.dart';
import 'package:luckez/pages/community_post_editor_page.dart';

class CommunityEditorNavigation {
  const CommunityEditorNavigation._();

  static Future<CommunityPostEditorResult?> open(
    BuildContext context, {
    required Future<void> Function(
            {required String title, required String content})
        onSubmit,
    CommunityPost? post,
  }) async {
    if (!context.mounted || ModalRoute.of(context)?.isCurrent != true) {
      return null;
    }
    return Navigator.of(context)
        .push<CommunityPostEditorResult>(MaterialPageRoute(
      builder: (_) => CommunityPostEditorPage(
        initialTitle: post?.title ?? '',
        initialContent: post?.content ?? '',
        appBarTitle: post == null ? '글쓰기' : '글 수정',
        submitLabel: post == null ? '등록' : '수정',
        savingLabel: post == null ? '등록 중' : '수정 중',
        onSubmit: onSubmit,
      ),
    ));
  }
}
