import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:luckez/models/community_my_comment.dart';
import 'package:luckez/models/session_state.dart';
import 'package:luckez/navigation/community_navigation.dart';
import 'package:luckez/repositories/community_repository.dart';
import 'package:luckez/widgets/community/activity_cards.dart';
import 'package:luckez/widgets/community/my_activity_list_page.dart';

class MyCommentsPage extends StatelessWidget {
  const MyCommentsPage({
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
  Widget build(BuildContext context) => MyActivityListPage<CommunityMyComment>(
        ownerId: userId,
        session: session,
        source: communityRepository,
        watchItems: communityRepository.watchMyComments,
        title: '내가 쓴 댓글',
        errorMessage: '내 댓글을 불러오지 못했어요',
        emptyMessage: '아직 작성한 댓글이 없어요',
        emptyIcon: Icons.mode_comment_outlined,
        itemBuilder: (context, item) => MyCommentActivityCard(
          comment: item,
          onTap: () {
            if (session.value.userId != userId) return;
            CommunityNavigation.openPost(
              context,
              session: session,
              repository: communityRepository,
              onLoginRequired: onLoginRequired,
              postId: item.postId,
            );
          },
        ),
      );
}
