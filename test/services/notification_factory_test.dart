import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/models/app_notification.dart';
import 'package:luckez/models/lotto_result_status.dart';
import 'package:luckez/models/notification_draft.dart';
import 'package:luckez/services/notification_factory.dart';

void main() {
  const factory = NotificationFactory();

  NotificationDraft comment(String content) => factory.postComment(
        postId: 'post',
        commentId: 'comment',
        commentAuthorId: 'author',
        commentAuthorName: ' 이름 ',
        commentContent: content,
      );

  test('댓글 알림의 ID, 문구, 이동 대상과 작성자를 구성한다', () {
    final draft = comment('  내용  ');
    expect(draft.id, 'comment_post_comment');
    expect(draft.toMap(), {
      'type': AppNotificationType.postComment.value,
      'title': '내 글에 댓글이 달렸어요',
      'message': ' 이름 : 내용',
      'targetType': AppNotificationTargetType.communityPost,
      'targetId': 'post',
      'round': null,
      'isRead': false,
      'readAt': null,
      'actorId': 'author',
      'actorName': ' 이름 ',
    });
  });

  for (final character in ['a', '가']) {
    for (final length in [39, 40, 41]) {
      test('$character 댓글 $length자 경계에서 기존 줄임 규칙을 유지한다', () {
        final content = character * length;
        final expected = length > 40 ? '${character * 40}...' : content;
        expect(comment(' $content ').message, ' 이름 : $expected');
      });
    }
  }

  test('빈 댓글과 내부 줄바꿈을 임의로 변경하지 않는다', () {
    expect(comment('  ').message, ' 이름 : ');
    expect(comment(' 첫줄\n다음줄 ').message, ' 이름 : 첫줄\n다음줄');
  });

  test('좋아요 알림 문구와 이동 대상, 작성자를 구성한다', () {
    final draft = factory.postLike(
      postId: 'post',
      likerUserId: 'liker',
      likerName: '이름',
    );
    expect(draft.id, 'like_post_liker');
    expect(draft.toMap(), {
      'type': AppNotificationType.postLike.value,
      'title': '내 글에 좋아요가 눌렸어요',
      'message': '이름님이 내 글을 좋아해요',
      'targetType': AppNotificationTargetType.communityPost,
      'targetId': 'post',
      'round': null,
      'isRead': false,
      'readAt': null,
      'actorId': 'liker',
      'actorName': '이름',
    });
  });

  const labels = {
    LottoResultStatus.first: '1등',
    LottoResultStatus.second: '2등',
    LottoResultStatus.third: '3등',
    LottoResultStatus.fourth: '4등',
    LottoResultStatus.fifth: '5등',
    LottoResultStatus.pending: null,
    LottoResultStatus.notWon: null,
  };
  for (final entry in labels.entries) {
    test('${entry.key.name} 결과의 문구와 회차 이동 정보를 구성한다', () {
      final draft = factory.winningResult(
        round: 1238,
        savedNumbersCount: 3,
        bestResultStatus: entry.key,
      );
      expect(draft.id, 'winning_result_1238');
      expect(draft.toMap(), {
        'type': AppNotificationType.winningResult.value,
        'title': '1238회 당첨 결과가 확인됐어요',
        'message': entry.value == null
            ? '저장한 번호 3개의 결과를 확인해보세요.'
            : '저장한 번호 중 ${entry.value}이 있어요.',
        'targetType': AppNotificationTargetType.savedNumber,
        'targetId': null,
        'round': 1238,
        'isRead': false,
        'readAt': null,
      });
    });
  }

  test('저장 개수가 0이어도 기존 문구를 유지한다', () {
    expect(
        factory
            .winningResult(
                round: 1,
                savedNumbersCount: 0,
                bestResultStatus: LottoResultStatus.notWon)
            .message,
        '저장한 번호 0개의 결과를 확인해보세요.');
  });

  test('같은 식별자는 같은 ID를 만들고 다른 식별자는 구분한다', () {
    expect(comment('수정 전').id, comment('수정 후').id);
    expect(
        factory.postCommentNotificationId(postId: 'post', commentId: 'other'),
        isNot(comment('').id));
    expect(
        factory.postLikeNotificationId(postId: 'post', likerUserId: 'a'),
        isNot(
            factory.postLikeNotificationId(postId: 'post', likerUserId: 'b')));
    expect(factory.winningResultNotificationId(1),
        isNot(factory.winningResultNotificationId(2)));
  });

  test('초안은 서버 시각과 문서 ID 없이 매번 독립적인 맵을 반환한다', () {
    const draft = NotificationDraft(
        id: 'notice',
        type: AppNotificationType.notice,
        title: '공지',
        message: '내용');
    final data = draft.toMap();
    expect(
        data.keys,
        unorderedEquals([
          'type',
          'title',
          'message',
          'targetType',
          'targetId',
          'round',
          'isRead',
          'readAt',
        ]));
    data['isRead'] = true;
    expect(draft.toMap()['isRead'], false);
    expect(draft.toMap()['targetId'], isNull);
  });

  test('빈 작성자 문자열도 기존 저장 필드에 포함한다', () {
    final data =
        factory.postLike(postId: 'p', likerUserId: '', likerName: '').toMap();
    expect(data['actorId'], '');
    expect(data['actorName'], '');
  });
}
