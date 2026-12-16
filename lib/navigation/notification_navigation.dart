import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:luckez/models/app_notification.dart';
import 'package:luckez/models/session_state.dart';
import 'package:luckez/navigation/community_navigation.dart';
import 'package:luckez/repositories/community_repository.dart';

class NotificationNavigation {
  const NotificationNavigation._();

  static Future<void> open(
    BuildContext context, {
    required AppNotification notification,
    required String ownerId,
    required ValueListenable<SessionState> session,
    required CommunityRepository communityRepository,
    required VoidCallback onLoginRequired,
    required VoidCallback onSavedNumbersPressed,
    required bool Function() isActive,
  }) async {
    if (!context.mounted ||
        ModalRoute.of(context)?.isCurrent != true ||
        session.value.userId != ownerId ||
        !isActive()) {
      return;
    }

    if (notification.targetType == AppNotificationTargetType.savedNumber) {
      onSavedNumbersPressed();
      return;
    }

    final postId = notification.targetId;
    if (notification.targetType == AppNotificationTargetType.communityPost &&
        postId != null &&
        postId.isNotEmpty) {
      await CommunityNavigation.openPost(
        context,
        session: session,
        repository: communityRepository,
        onLoginRequired: onLoginRequired,
        postId: postId,
        isActive: () => session.value.userId == ownerId && isActive(),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('연결 화면은 준비 중이에요'),
      duration: Duration(seconds: 1),
    ));
  }
}
