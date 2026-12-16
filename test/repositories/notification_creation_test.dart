import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/models/app_notification.dart';
import 'package:luckez/models/lotto_result_status.dart';
import 'package:luckez/repositories/notification_repository.dart';

void main() {
  late _Firestore firestore;
  late NotificationRepository repository;
  setUp(() {
    firestore = _Firestore();
    repository = NotificationRepository(firestore: firestore);
  });

  test('일반 알림은 기존 경로와 서버 타임스탬프로 저장한다', () async {
    await repository.create(
        userId: 'user',
        notificationId: 'notice',
        type: AppNotificationType.notice,
        title: '공지',
        message: '내용');
    final write = firestore.writes.single;
    expect(write.path, 'users/user/notifications/notice');
    expect(write.data, {
      'type': 'notice',
      'title': '공지',
      'message': '내용',
      'targetType': null,
      'targetId': null,
      'round': null,
      'isRead': false,
      'readAt': null,
      'createdAt': isA<FieldValue>(),
    });
  });

  test('당첨 결과는 기존 회차 ID와 이동 정보를 저장한다', () async {
    await repository.createWinningResultNotification(
        userId: 'user',
        round: 1238,
        savedNumbersCount: 2,
        bestResultStatus: LottoResultStatus.fifth);
    final write = firestore.writes.single;
    expect(write.path, 'users/user/notifications/winning_result_1238');
    expect(write.data['message'], '저장한 번호 중 5등이 있어요.');
    expect(write.data['targetType'], AppNotificationTargetType.savedNumber);
    expect(write.data['round'], 1238);
    expect(write.data['createdAt'], isA<FieldValue>());
    expect(write.data.containsKey('actorId'), false);
  });

  for (final own in [false, true]) {
    test('댓글 알림은 전달된 트랜잭션에 쓰고 자기 댓글은 제외한다: $own', () {
      final transaction = _Transaction();
      repository.setPostCommentNotificationInTransaction(
          transaction: transaction,
          postAuthorId: 'owner',
          postId: 'post',
          commentId: 'comment',
          commentAuthorId: own ? 'owner' : 'author',
          commentAuthorName: '이름',
          commentContent: ' 내용 ');
      expect(firestore.writes, isEmpty);
      if (own) {
        expect(transaction.writes, isEmpty);
      } else {
        final write = transaction.writes.single;
        expect(write.path, 'users/owner/notifications/comment_post_comment');
        expect(write.data['message'], '이름: 내용');
        expect(write.data['actorId'], 'author');
        expect(write.data['targetId'], 'post');
        expect(write.data['createdAt'], isA<FieldValue>());
      }
    });

    test('좋아요 알림은 전달된 트랜잭션에 쓰고 자기 좋아요는 제외한다: $own', () {
      final transaction = _Transaction();
      repository.setPostLikeNotificationInTransaction(
          transaction: transaction,
          postAuthorId: 'owner',
          postId: 'post',
          likerUserId: own ? 'owner' : 'liker',
          likerName: '이름');
      expect(firestore.writes, isEmpty);
      if (own) {
        expect(transaction.writes, isEmpty);
      } else {
        final write = transaction.writes.single;
        expect(write.path, 'users/owner/notifications/like_post_liker');
        expect(write.data['message'], '이름님이 내 글을 좋아해요');
        expect(write.data['actorId'], 'liker');
        expect(write.data['targetId'], 'post');
        expect(write.data['createdAt'], isA<FieldValue>());
      }
    });
  }

  test('기존 공개 ID 및 문서 경로 API를 유지한다', () {
    expect(repository.postCommentNotificationId(postId: 'p', commentId: 'c'),
        'comment_p_c');
    expect(repository.postLikeNotificationId(postId: 'p', likerUserId: 'u'),
        'like_p_u');
    expect(repository.winningResultNotificationId(1), 'winning_result_1');
    expect(
        repository.notificationDocument(userId: 'u', notificationId: 'n').path,
        'users/u/notifications/n');
  });
}

class _Write {
  _Write(this.path, this.data);
  final String path;
  final Map<String, dynamic> data;
}

class _Firestore implements FirebaseFirestore {
  final writes = <_Write>[];
  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) =>
      _Collection(collectionPath, writes);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// 실제 Firebase 연결 없이 저장 경로와 쓰기 데이터를 확인하기 위한 테스트 대역입니다.
// ignore: subtype_of_sealed_class
class _Collection implements CollectionReference<Map<String, dynamic>> {
  _Collection(this.path, this.writes);
  @override
  final String path;
  final List<_Write> writes;
  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) =>
      _Document('${this.path}/$path', writes);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// SDK 타입의 구현은 저장 동작을 검증하는 테스트 내부로만 제한합니다.
// ignore: subtype_of_sealed_class
class _Document implements DocumentReference<Map<String, dynamic>> {
  _Document(this.path, this.writes);
  @override
  final String path;
  final List<_Write> writes;
  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) =>
      _Collection('$path/$collectionPath', writes);
  @override
  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) async {
    writes.add(_Write(path, data));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Transaction implements Transaction {
  final writes = <_Write>[];
  @override
  Transaction set<T>(DocumentReference<T> documentReference, T data,
      [SetOptions? options]) {
    writes.add(_Write(documentReference.path, data as Map<String, dynamic>));
    return this;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
