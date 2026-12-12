import 'package:flutter/material.dart';
import 'package:luckez/models/community_post.dart';
import 'package:luckez/pages/community_post_detail_page.dart';
import 'package:luckez/pages/community_post_editor_page.dart';
import 'package:luckez/repositories/community_repository.dart';
import 'package:luckez/services/community_permission_policy.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/theme/app_layout.dart';
import 'package:luckez/widgets/app_card.dart';

class CommunityPage extends StatelessWidget {
  const CommunityPage({
    super.key,
    required this.currentUserId,
    required this.currentUserName,
    required this.isAdmin,
    required this.onLoginRequired,
    required this.bottomBarExtent,
    this.communityRepository,
  });

  static final _communityRepository = CommunityRepository();
  static const _permissions = CommunityPermissionPolicy();

  final String? currentUserId;
  final String? currentUserName;
  final bool isAdmin;
  final VoidCallback onLoginRequired;
  final double bottomBarExtent;
  final CommunityRepository? communityRepository;

  CommunityRepository get _repository =>
      communityRepository ?? _communityRepository;

  @override
  Widget build(BuildContext context) {
    final buttonBottom = bottomBarExtent + shellFloatingActionGap;
    final listBottomPadding = buttonBottom + 56 + shellFloatingActionGap;
    return ColoredBox(
      color: const Color(0xffF7F7F8),
      child: PageContentWidth(
        child: Stack(
          children: [
            StreamBuilder<List<CommunityPost>>(
              stream: _repository.watchPosts(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return _CommunitySkeletonList(
                      bottomPadding: listBottomPadding);
                }

                if (snapshot.hasError) {
                  return const _CommunityStateMessage(
                    icon: Icons.cloud_off_outlined,
                    message: '게시글을 불러오지 못했어요',
                  );
                }

                final posts = snapshot.data ?? const <CommunityPost>[];

                if (posts.isEmpty) {
                  return const _CommunityStateMessage(
                    icon: Icons.forum_outlined,
                    message: '아직 작성된 글이 없어요',
                  );
                }

                return ListView.separated(
                  padding: EdgeInsets.fromLTRB(20, 12, 20, listBottomPadding),
                  itemCount: posts.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    return _CommunityPostCard(
                      key: ValueKey(posts[index].id),
                      post: posts[index],
                      communityRepository: _repository,
                      currentUserId: currentUserId,
                      currentUserName: currentUserName,
                      isAdmin: isAdmin,
                      onLoginRequired: onLoginRequired,
                    );
                  },
                );
              },
            ),
            Positioned(
              right: 20,
              bottom: buttonBottom,
              child: FloatingActionButton.extended(
                onPressed: () => _openEditor(context),
                backgroundColor: mainColor,
                foregroundColor: whiteColor,
                elevation: 0,
                icon: const Icon(Icons.edit_outlined),
                label: const Text(
                  '글쓰기',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openEditor(BuildContext context) {
    final userId = currentUserId;

    if (!_permissions.canInteract(userId)) {
      onLoginRequired();
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CommunityPostEditorPage(
          onSubmit: ({required title, required content}) {
            return _repository.createPost(
              title: title,
              content: content,
              authorId: userId!,
              authorName: currentUserName ?? '익명',
            );
          },
        ),
      ),
    );
  }
}

class _CommunityPostCard extends StatefulWidget {
  static const _permissions = CommunityPermissionPolicy();
  const _CommunityPostCard({
    super.key,
    required this.post,
    required this.communityRepository,
    required this.currentUserId,
    required this.currentUserName,
    required this.isAdmin,
    required this.onLoginRequired,
  });

  final CommunityPost post;
  final CommunityRepository communityRepository;
  final String? currentUserId;
  final String? currentUserName;
  final bool isAdmin;
  final VoidCallback onLoginRequired;

  @override
  State<_CommunityPostCard> createState() => _CommunityPostCardState();
}

class _CommunityPostCardState extends State<_CommunityPostCard> {
  late Stream<bool> _isLikedStream;
  bool _isLiking = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _bindLike();
  }

  void _bindLike() {
    _isLikedStream = widget.communityRepository.watchPostLike(
      postId: widget.post.id,
      userId: widget.currentUserId,
    );
  }

  @override
  void didUpdateWidget(_CommunityPostCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.post.id != widget.post.id ||
        oldWidget.currentUserId != widget.currentUserId ||
        oldWidget.communityRepository != widget.communityRepository) {
      _generation++;
      _isLiking = false;
      _bindLike();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: whiteColor,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => CommunityPostDetailPage(
                post: widget.post,
                currentUserId: widget.currentUserId,
                currentUserName: widget.currentUserName,
                isAdmin: widget.isAdmin,
                onLoginRequired: widget.onLoginRequired,
                communityRepository: widget.communityRepository,
              ),
            ),
          );
        },
        child: AppCard(
          showShadow: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.post.title.isEmpty ? '제목 없음' : widget.post.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: blackColor,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.post.content,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xff555555),
                  fontSize: 13,
                  height: 1.35,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${widget.post.authorName} · ${_formatDate(widget.post.createdAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: greyColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  StreamBuilder<bool>(
                    stream: _isLikedStream,
                    initialData: false,
                    builder: (context, snapshot) {
                      final isLiked = snapshot.data ?? false;

                      return _PostCountButton(
                        icon: isLiked ? Icons.favorite : Icons.favorite_border,
                        color: isLiked ? mainColor : greyColor,
                        count: widget.post.likeCount,
                        isLoading: _isLiking,
                        onPressed: _isLiking ? null : _toggleLike,
                      );
                    },
                  ),
                  const SizedBox(width: 10),
                  _PostCountButton(
                    icon: Icons.mode_comment_outlined,
                    color: greyColor,
                    count: widget.post.commentCount,
                    onPressed: null,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 1) {
      return '방금 전';
    }

    if (difference.inHours < 1) {
      return '${difference.inMinutes}분 전';
    }

    if (difference.inDays < 1) {
      return '${difference.inHours}시간 전';
    }

    if (difference.inDays < 7) {
      return '${difference.inDays}일 전';
    }

    return '${date.year}.${_twoDigits(date.month)}.${_twoDigits(date.day)}';
  }

  String _twoDigits(int value) {
    return value.toString().padLeft(2, '0');
  }

  Future<void> _toggleLike() async {
    final userId = widget.currentUserId;
    if (!_CommunityPostCard._permissions.canInteract(userId)) {
      widget.onLoginRequired();
      return;
    }
    if (_isLiking) return;
    final generation = _generation;
    final repository = widget.communityRepository;
    final postId = widget.post.id;
    final userName = widget.currentUserName ?? '익명';
    setState(() => _isLiking = true);
    try {
      await repository.togglePostLike(
          postId: postId, userId: userId!, userName: userName);
    } catch (_) {
      if (mounted &&
          generation == _generation &&
          ModalRoute.of(context)?.isCurrent == true) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('좋아요 처리에 실패했어요'),
          duration: Duration(seconds: 1),
        ));
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _isLiking = false);
      }
    }
  }
}

class _PostCountButton extends StatelessWidget {
  const _PostCountButton({
    required this.icon,
    required this.color,
    required this.count,
    required this.onPressed,
    this.isLoading = false,
  });

  final IconData icon;
  final Color color;
  final int count;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
                width: 15,
                height: 15,
                child: isLoading
                    ? CircularProgressIndicator(strokeWidth: 2, color: color)
                    : Icon(icon, size: 15, color: color)),
            const SizedBox(width: 4),
            Text(
              '$count',
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommunityStateMessage extends StatelessWidget {
  const _CommunityStateMessage({
    required this.icon,
    required this.message,
  });

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: greyColor,
            size: 34,
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: const TextStyle(
              color: greyColor,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _CommunitySkeletonList extends StatelessWidget {
  const _CommunitySkeletonList({required this.bottomPadding});

  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottomPadding),
      itemCount: 8,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, __) => const _CommunitySkeletonCard(),
    );
  }
}

class _CommunitySkeletonCard extends StatelessWidget {
  const _CommunitySkeletonCard();

  @override
  Widget build(BuildContext context) {
    return const AppCard(
      showShadow: false,
      child: SizedBox(
        height: 80,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SkeletonBar(width: 180, height: 16),
            SizedBox(height: 12),
            _SkeletonBar(width: double.infinity, height: 12),
            SizedBox(height: 8),
            _SkeletonBar(width: 220, height: 12),
            Spacer(),
            _SkeletonBar(width: 140, height: 11),
          ],
        ),
      ),
    );
  }
}

class _SkeletonBar extends StatelessWidget {
  const _SkeletonBar({
    required this.width,
    required this.height,
  });

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xffEEEEEE),
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}
