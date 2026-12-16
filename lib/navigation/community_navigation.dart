import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:luckez/models/community_post.dart';
import 'package:luckez/models/session_state.dart';
import 'package:luckez/pages/community_post_detail_page.dart';
import 'package:luckez/repositories/community_repository.dart';

class CommunityNavigation {
  const CommunityNavigation._();

  static Future<void> openPost(
    BuildContext context, {
    required ValueListenable<SessionState> session,
    required CommunityRepository repository,
    required VoidCallback onLoginRequired,
    required String postId,
    CommunityPost? initialPost,
    bool Function()? isActive,
  }) async {
    if (!context.mounted ||
        ModalRoute.of(context)?.isCurrent != true ||
        isActive?.call() == false) {
      return;
    }
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final origin = ModalRoute.of(context)!;
    final userId = session.value.userId;
    var post = initialPost;

    if (post == null) {
      // 로딩 경로를 즉시 올려 같은 목록에서 연속으로 상세 조회를 시작하지 않게 합니다.
      final loading = DialogRoute<void>(
        context: context,
        builder: (_) => const AlertDialog(
          content: SizedBox(
              height: 64, child: Center(child: CircularProgressIndicator())),
        ),
      );
      unawaited(navigator.push(loading));
      Object? error;
      try {
        post = await repository.fetchPost(postId);
      } catch (failure) {
        error = failure;
      }
      // 로딩을 닫고 나갔거나 다른 경로로 이동했다면 뒤늦게 상세를 열지 않습니다.
      final canContinue = context.mounted &&
          loading.isCurrent &&
          session.value.userId == userId &&
          isActive?.call() != false;
      if (navigator.mounted && loading.isActive) {
        if (loading.isCurrent) {
          navigator.pop();
        } else {
          navigator.removeRoute(loading);
        }
      }
      if (!canContinue) return;
      if (!origin.isCurrent || session.value.userId != userId) return;
      if (error != null || post == null) {
        messenger.showSnackBar(SnackBar(
          content: Text(error != null ? '게시글을 불러오지 못했어요' : '게시글을 찾을 수 없어요'),
          duration: const Duration(seconds: 1),
        ));
        return;
      }
    }

    if (!context.mounted ||
        !origin.isCurrent ||
        session.value.userId != userId ||
        isActive?.call() == false) {
      return;
    }
    await navigator.push<void>(MaterialPageRoute(
      builder: (_) => CommunityPostDetailPage(
        post: post!,
        session: session,
        onLoginRequired: onLoginRequired,
        communityRepository: repository,
      ),
    ));
  }
}
