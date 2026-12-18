import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/repositories/community_repository.dart';
import 'package:luckez/repositories/notification_repository.dart';

void main() {
  late _Firestore firestore;
  late CommunityRepository repository;

  setUp(() {
    firestore = _Firestore();
    repository = CommunityRepository(
      firestore: firestore,
      notificationRepository: NotificationRepository(firestore: firestore),
    );
  });

  test('새 게시글은 기존 필드와 함께 조회수 0을 저장한다', () async {
    await repository.createPost(
      title: '제목',
      content: '내용',
      authorId: 'author',
      authorName: '이름',
    );
    expect(firestore.addedCollections, ['communityPosts']);
    expect(firestore.addedData.single, {
      'title': '제목',
      'content': '내용',
      'authorId': 'author',
      'authorName': '이름',
      'commentCount': 0,
      'likeCount': 0,
      'viewCount': 0,
      'createdAt': isA<FieldValue>(),
      'updatedAt': isA<FieldValue>(),
      'deletedAt': null,
    });
  });

  test('조회수는 문서를 읽지 않고 원자적으로 1 증가시키도록 요청한다', () async {
    await repository.incrementPostViewCount('post');
    expect(firestore.updatedPaths, ['communityPosts/post']);
    expect(
        firestore.updatedData.single, {'viewCount': FieldValue.increment(1)});
    expect(firestore.addedData, isEmpty);
  });

  test('반복 호출마다 증가 요청을 보내고 중복 집계 판단은 하지 않는다', () async {
    await repository.incrementPostViewCount('post');
    await repository.incrementPostViewCount('post');
    expect(
        firestore.updatedPaths, ['communityPosts/post', 'communityPosts/post']);
    expect(firestore.updatedData, [
      {'viewCount': FieldValue.increment(1)},
      {'viewCount': FieldValue.increment(1)},
    ]);
  });

  test('조회수 저장 실패는 호출자에게 전달하고 자체 재시도하지 않는다', () async {
    final error = StateError('저장 실패');
    firestore.writeError = error;
    await expectLater(
        repository.incrementPostViewCount('post'), throwsA(same(error)));
    expect(firestore.updatedPaths, ['communityPosts/post']);
  });

  test('게시글 수정은 조회수를 덮어쓰지 않는다', () async {
    await repository.updatePost(
        postId: 'post', title: '수정 제목', content: '수정 내용');
    expect(firestore.updatedPaths, ['communityPosts/post']);
    expect(firestore.updatedData.single, {
      'title': '수정 제목',
      'content': '수정 내용',
      'updatedAt': isA<FieldValue>(),
    });
  });
}

class _Firestore implements FirebaseFirestore {
  final addedCollections = <String>[];
  final addedData = <Map<String, dynamic>>[];
  final updatedPaths = <String>[];
  final updatedData = <Map<Object, Object?>>[];
  Object? writeError;

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) =>
      _Collection(collectionPath, this);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// 실제 Firebase 연결 없이 쓰기 경로와 증가 연산을 검증하는 테스트 대역입니다.
// ignore: subtype_of_sealed_class
class _Collection implements CollectionReference<Map<String, dynamic>> {
  _Collection(this.path, this.firestore);
  @override
  final String path;
  @override
  final _Firestore firestore;

  @override
  Future<DocumentReference<Map<String, dynamic>>> add(
      Map<String, dynamic> data) async {
    firestore.addedCollections.add(path);
    firestore.addedData.add(Map.of(data));
    if (firestore.writeError case final error?) throw error;
    return doc('generated');
  }

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) =>
      _Document('${this.path}/$path', firestore);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// SDK 타입 구현은 테스트 내부에만 두고 서버의 증가 연산 자체를 재구현하지 않습니다.
// ignore: subtype_of_sealed_class
class _Document implements DocumentReference<Map<String, dynamic>> {
  _Document(this.path, this.firestore);
  @override
  final String path;
  @override
  final _Firestore firestore;

  @override
  Future<void> update(Map<Object, Object?> data) async {
    firestore.updatedPaths.add(path);
    firestore.updatedData.add(Map.of(data));
    if (firestore.writeError case final error?) throw error;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
