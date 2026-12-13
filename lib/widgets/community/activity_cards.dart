import 'package:flutter/material.dart';
import 'package:luckez/models/community_post.dart';
import 'package:luckez/models/community_my_comment.dart';
import 'package:luckez/models/community_liked_post.dart';
import 'package:luckez/services/community_date_formatter.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/widgets/community/activity_item_frame.dart';

class MyPostActivityCard extends StatelessWidget {
  const MyPostActivityCard({
    super.key,
    required this.post,
    required this.onTap,
  });

  final CommunityPost post;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActivityItemFrame(
      icon: Icons.article_outlined,
      onTap: onTap,
      crossAxisAlignment: CrossAxisAlignment.start,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            post.title.isEmpty ? '제목 없음' : post.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: blackColor,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            post.content,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xff555555),
              fontSize: 13,
              height: 1.35,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                CommunityDateFormatter.date(post.createdAt),
                style: const TextStyle(
                  color: greyColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              _ActivityCount(
                  icon: Icons.favorite_border, count: post.likeCount),
              _ActivityCount(
                  icon: Icons.mode_comment_outlined, count: post.commentCount),
            ],
          ),
        ],
      ),
    );
  }
}

class MyCommentActivityCard extends StatelessWidget {
  const MyCommentActivityCard({
    super.key,
    required this.comment,
    required this.onTap,
  });

  final CommunityMyComment comment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActivityItemFrame(
      icon: Icons.mode_comment_outlined,
      onTap: onTap,
      crossAxisAlignment: CrossAxisAlignment.start,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            comment.postTitle.isEmpty ? '제목 없음' : comment.postTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: blackColor,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            comment.content,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xff555555),
              fontSize: 13,
              height: 1.35,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${CommunityDateFormatter.date(comment.createdAt)} 작성',
            style: const TextStyle(
              color: greyColor,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class LikedPostActivityCard extends StatelessWidget {
  const LikedPostActivityCard({
    super.key,
    required this.likedPost,
    required this.onTap,
  });

  final CommunityLikedPost likedPost;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActivityItemFrame(
      icon: Icons.favorite,
      onTap: onTap,
      crossAxisAlignment: CrossAxisAlignment.center,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            likedPost.title.isEmpty ? '제목 없음' : likedPost.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: blackColor,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '${likedPost.authorName} · ${CommunityDateFormatter.date(likedPost.likedAt)} 좋아요',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: greyColor,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityCount extends StatelessWidget {
  const _ActivityCount({required this.icon, required this.count});

  final IconData icon;
  final int count;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: greyColor, size: 14),
          const SizedBox(width: 3),
          Text('$count',
              style: const TextStyle(
                color: greyColor,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              )),
        ],
      );
}
