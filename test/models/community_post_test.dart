import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/models/community_post.dart';

void main() {
  final createdAt = DateTime(2026, 12, 18, 12);

  CommunityPost post() => CommunityPost(
        id: 'post',
        title: '제목',
        content: '내용',
        authorId: 'author',
        authorName: '이름',
        commentCount: 2,
        likeCount: 3,
        createdAt: createdAt,
      );

  test('조회수를 지정하지 않은 게시글의 기본값은 0이다', () {
    expect(post().viewCount, 0);
  });

  for (final value in [null, 0, 12]) {
    test('Firestore 조회수 $value를 기존 필드와 함께 읽는다', () {
      final parsed = CommunityPost.fromMap('post', {
        'title': '제목',
        'content': '내용',
        'authorId': 'author',
        'authorName': '이름',
        'commentCount': 2,
        'likeCount': 3,
        'createdAt': Timestamp.fromDate(createdAt),
        'viewCount': value,
      });
      expect(parsed.viewCount, value ?? 0);
      expect(parsed.id, 'post');
      expect(parsed.title, '제목');
      expect(parsed.content, '내용');
      expect(parsed.authorId, 'author');
      expect(parsed.authorName, '이름');
      expect(parsed.commentCount, 2);
      expect(parsed.likeCount, 3);
      expect(parsed.createdAt, createdAt);
    });
  }

  test('조회수 필드가 없는 기존 문서는 0으로 읽는다', () {
    expect(CommunityPost.fromMap('legacy', {}).viewCount, 0);
  });

  test('제목과 내용을 수정해도 기존 조회수와 나머지 정보를 유지한다', () {
    final original = CommunityPost.fromMap('post', {
      'title': '제목',
      'content': '내용',
      'authorId': 'author',
      'authorName': '이름',
      'commentCount': 2,
      'likeCount': 3,
      'viewCount': 12,
      'createdAt': createdAt,
      'deletedAt': createdAt,
    });
    final updatedAt = createdAt.add(const Duration(hours: 1));
    final edited = original.copyWith(
      title: '수정 제목',
      content: '수정 내용',
      updatedAt: updatedAt,
    );
    expect(edited.viewCount, 12);
    expect(original.viewCount, 12);
    expect(edited.title, '수정 제목');
    expect(edited.content, '수정 내용');
    expect(edited.updatedAt, updatedAt);
    expect(edited.id, original.id);
    expect(edited.authorId, original.authorId);
    expect(edited.authorName, original.authorName);
    expect(edited.commentCount, original.commentCount);
    expect(edited.likeCount, original.likeCount);
    expect(edited.createdAt, original.createdAt);
    expect(edited.deletedAt, original.deletedAt);
    expect(post().copyWith().viewCount, 0);
  });
}
