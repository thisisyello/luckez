import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/models/community_post.dart';
import 'package:luckez/pages/community_page.dart';
import 'package:luckez/repositories/community_repository.dart';
import 'package:luckez/widgets/app_card.dart';
import 'package:luckez/widgets/community/post_content_card.dart';

import '../support/community_test_session.dart';

void main() {
  CommunityPost post(int views, {int count = 3}) => CommunityPost(
        id: 'post',
        title: '게시글',
        content: '본문',
        authorId: 'author',
        authorName: '아주 긴 작성자 이름입니다',
        commentCount: count,
        likeCount: count,
        viewCount: views,
        createdAt: DateTime(2026, 12, 18),
      );

  for (final width in [320.0, 390.0, 1200.0]) {
    testWidgets('목록 조회수 아이콘 표시와 스트림 갱신, 폭 $width', (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = _Repository();
      addTearDown(repository.posts.close);
      final session = communitySession();
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: CommunityPage(
        session: session,
        onLoginRequired: () {},
        bottomBarExtent: 80,
        communityRepository: repository,
      ))));
      repository.posts.add([post(15)]);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
      expect(find.byTooltip('조회수'), findsOneWidget);
      expect(find.text('15'), findsOneWidget);
      final card = tester.getRect(find.byType(AppCard));
      final views = tester.getRect(find.byTooltip('조회수'));
      expect(views.right, closeTo(card.right - 17, 0.1));
      final icons = [
        find.byIcon(Icons.favorite_border),
        find.byIcon(Icons.mode_comment_outlined),
        find.byIcon(Icons.visibility_outlined),
      ];
      final iconRects = icons.map(tester.getRect).toList();
      final indicators = icons
          .map((icon) =>
              find.ancestor(of: icon, matching: find.byType(InkWell)).first)
          .toList();
      final indicatorRects = indicators.map(tester.getRect).toList();
      for (var index = 1; index < icons.length; index++) {
        expect(iconRects[index].size, iconRects.first.size);
        expect(iconRects[index].center.dy,
            closeTo(iconRects.first.center.dy, 0.1));
        expect(indicatorRects[index].height,
            closeTo(indicatorRects.first.height, 0.1));
        expect(
            indicatorRects[index].top, closeTo(indicatorRects.first.top, 0.1));
        expect(indicatorRects[index].left - indicatorRects[index - 1].right,
            closeTo(10, 0.1));
      }
      final numbers =
          find.descendant(of: find.byType(AppCard), matching: find.text('3'));
      final viewNumber = tester.getRect(find.text('15'));
      for (final number in [numbers.first, numbers.last]) {
        expect(tester.getRect(number).center.dy,
            closeTo(viewNumber.center.dy, 0.1));
      }
      expect(tester.widget<InkWell>(indicators.first).onTap, isNotNull);
      expect(tester.widget<InkWell>(indicators[1]).onTap, isNull);
      expect(tester.widget<InkWell>(indicators[2]).onTap, isNull);
      repository.posts.add([post(16)]);
      await tester.pumpAndSettle();
      expect(find.text('16'), findsOneWidget);
      expect(find.text('15'), findsNothing);
      repository.posts.add([post(123456789, count: 123456789)]);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('상세 좋아요와 조회수는 양끝에 배치되고 폭 $width에 들어간다', (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Padding(
        padding: const EdgeInsets.all(20),
        child: PostContentCard(
          post: post(15),
          formattedDate: '2026.12.18 12:00',
          isLikedStream: Stream.value(false),
          likeCount: 3,
          viewCount: 15,
          onToggleLike: (_) async {},
        ),
      ))));
      await tester.pumpAndSettle();
      final like = tester.getRect(find.byType(OutlinedButton));
      final views = tester.getRect(find.text('조회 15'));
      expect(like.right, lessThan(views.left));
      expect((like.center.dy - views.center.dy).abs(), lessThan(1));
      expect(tester.takeException(), isNull);
    });
  }
}

class _Repository implements CommunityRepository {
  final posts = StreamController<List<CommunityPost>>();

  @override
  Stream<List<CommunityPost>> watchPosts() => posts.stream;

  @override
  Stream<bool> watchPostLike(
          {required String postId, required String? userId}) =>
      Stream.value(false);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
