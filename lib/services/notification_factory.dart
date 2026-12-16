import 'package:luckez/models/app_notification.dart';
import 'package:luckez/models/lotto_result_status.dart';
import 'package:luckez/models/notification_draft.dart';

class NotificationFactory {
  const NotificationFactory();

  static const _commentMessageMaxLength = 40;

  String postCommentNotificationId(
          {required String postId, required String commentId}) =>
      'comment_${postId}_$commentId';

  String postLikeNotificationId(
          {required String postId, required String likerUserId}) =>
      'like_${postId}_$likerUserId';

  String winningResultNotificationId(int round) => 'winning_result_$round';

  NotificationDraft postComment({
    required String postId,
    required String commentId,
    required String commentAuthorId,
    required String commentAuthorName,
    required String commentContent,
  }) =>
      NotificationDraft(
        id: postCommentNotificationId(postId: postId, commentId: commentId),
        type: AppNotificationType.postComment,
        title: '내 글에 댓글이 달렸어요',
        message: '$commentAuthorName: ${_shorten(commentContent)}',
        targetType: AppNotificationTargetType.communityPost,
        targetId: postId,
        actorId: commentAuthorId,
        actorName: commentAuthorName,
      );

  NotificationDraft postLike({
    required String postId,
    required String likerUserId,
    required String likerName,
  }) =>
      NotificationDraft(
        id: postLikeNotificationId(postId: postId, likerUserId: likerUserId),
        type: AppNotificationType.postLike,
        title: '내 글에 좋아요가 눌렸어요',
        message: '$likerName님이 내 글을 좋아해요',
        targetType: AppNotificationTargetType.communityPost,
        targetId: postId,
        actorId: likerUserId,
        actorName: likerName,
      );

  NotificationDraft winningResult({
    required int round,
    required int savedNumbersCount,
    required LottoResultStatus bestResultStatus,
  }) {
    final resultLabel = switch (bestResultStatus) {
      LottoResultStatus.first => '1등',
      LottoResultStatus.second => '2등',
      LottoResultStatus.third => '3등',
      LottoResultStatus.fourth => '4등',
      LottoResultStatus.fifth => '5등',
      LottoResultStatus.pending || LottoResultStatus.notWon => null,
    };
    return NotificationDraft(
      id: winningResultNotificationId(round),
      type: AppNotificationType.winningResult,
      title: '$round회 당첨 결과가 확인됐어요',
      message: resultLabel == null
          ? '저장한 번호 $savedNumbersCount개의 결과를 확인해보세요.'
          : '저장한 번호 중 $resultLabel이 있어요.',
      targetType: AppNotificationTargetType.savedNumber,
      round: round,
    );
  }

  String _shorten(String value) {
    final trimmed = value.trim();
    if (trimmed.length <= _commentMessageMaxLength) return trimmed;
    return '${trimmed.substring(0, _commentMessageMaxLength)}...';
  }
}
