import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:luckez/models/community_post.dart';
import 'package:luckez/models/session_state.dart';
import 'package:luckez/navigation/community_navigation.dart';
import 'package:luckez/repositories/community_repository.dart';
import 'package:luckez/widgets/community/activity_cards.dart';
import 'package:luckez/widgets/community/my_activity_list_page.dart';

class MyPostsPage extends StatelessWidget {
  const MyPostsPage({
    super.key,
    required this.userId,
    required this.session,
    required this.communityRepository,
    required this.onLoginRequired,
  });

  final String userId;
  final ValueListenable<SessionState> session;
  final CommunityRepository communityRepository;
  final VoidCallback onLoginRequired;

  @override
  Widget build(BuildContext context) => MyActivityListPage<CommunityPost>(
        ownerId: userId,
        session: session,
        source: communityRepository,
        watchItems: communityRepository.watchMyPosts,
        title: '내가 쓴 글',
        errorMessage: '내가 쓴 글을 불러오지 못했어요',
        emptyMessage: '아직 작성한 글이 없어요',
        emptyIcon: Icons.article_outlined,
        itemBuilder: (context, item) => MyPostActivityCard(
          post: item,
          onTap: () {
            if (session.value.userId != userId) return;
            CommunityNavigation.openPost(
              context,
              session: session,
              repository: communityRepository,
              onLoginRequired: onLoginRequired,
              postId: item.id,
              initialPost: item,
            );
          },
        ),
      );
}
