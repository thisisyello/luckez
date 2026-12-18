import 'package:flutter/material.dart';
import 'package:luckez/models/community_post.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/widgets/app_card.dart';

class PostContentCard extends StatelessWidget {
  const PostContentCard({
    super.key,
    required this.post,
    required this.formattedDate,
    required this.isLikedStream,
    required this.likeCount,
    required this.viewCount,
    required this.onToggleLike,
    this.isTogglingLike = false,
    this.enabled = true,
  });

  final CommunityPost post;
  final String formattedDate;
  final Stream<bool> isLikedStream;
  final int likeCount;
  final int viewCount;
  final Future<void> Function(bool isLiked) onToggleLike;
  final bool isTogglingLike;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(18),
      showShadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            post.title.isEmpty ? '제목 없음' : post.title,
            style: const TextStyle(
              color: blackColor,
              fontSize: 20,
              height: 1.25,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  post.authorName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: greyColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                formattedDate,
                style: const TextStyle(
                  color: greyColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Divider(height: 1, color: Color(0xffEEEEEE)),
          const SizedBox(height: 18),
          Text(
            post.content,
            style: const TextStyle(
              color: Color(0xff333333),
              fontSize: 15,
              height: 1.55,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                  child: StreamBuilder<bool>(
                stream: isLikedStream,
                initialData: false,
                builder: (context, snapshot) {
                  final isLiked = snapshot.data ?? false;

                  return _PostLikeButton(
                    isLiked: isLiked,
                    likeCount: likeCount,
                    isLoading: isTogglingLike,
                    onPressed: isTogglingLike || !enabled
                        ? null
                        : () => onToggleLike(isLiked),
                  );
                },
              )),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  '조회 $viewCount',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: greyColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PostLikeButton extends StatelessWidget {
  const _PostLikeButton({
    required this.isLiked,
    required this.likeCount,
    required this.onPressed,
    required this.isLoading,
  });

  final bool isLiked;
  final int likeCount;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: isLoading
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2))
          : Icon(
              isLiked ? Icons.favorite : Icons.favorite_border,
              size: 18,
            ),
      label: Text('좋아요 $likeCount'),
      style: OutlinedButton.styleFrom(
        foregroundColor: isLiked ? mainColor : greyColor,
        side: BorderSide(
          color: isLiked ? mainColor : borderColor,
        ),
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        textStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
