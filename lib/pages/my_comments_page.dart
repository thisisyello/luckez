import 'package:flutter/material.dart';
import 'package:luckez/models/community_my_comment.dart';
import 'package:flutter/foundation.dart';
import 'package:luckez/models/session_state.dart';
import 'package:luckez/navigation/community_navigation.dart';
import 'package:luckez/widgets/community/community_session_gate.dart';
import 'package:luckez/repositories/community_repository.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/theme/app_layout.dart';
import 'package:luckez/widgets/app_card.dart';

class MyCommentsPage extends StatefulWidget {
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
  State<MyCommentsPage> createState() => _MyCommentsPageState();
}

class _MyCommentsPageState extends State<MyCommentsPage> {
  late Stream<List<CommunityMyComment>> _stream;

  @override
  void initState() {
    super.initState();
    _bindStream();
    widget.session.addListener(_handleSessionChange);
  }

  void _bindStream() {
    _stream = widget.communityRepository.watchMyComments(widget.userId);
    _boundUserId = widget.session.value.userId;
  }

  String? _boundUserId;
  void _handleSessionChange() {
    final userId = widget.session.value.userId;
    if (_boundUserId != userId) {
      _boundUserId = userId;
      if (userId == widget.userId) _bindStream();
    }
  }

  @override
  void didUpdateWidget(MyCommentsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session) {
      oldWidget.session.removeListener(_handleSessionChange);
      widget.session.addListener(_handleSessionChange);
    }
    if (oldWidget.userId != widget.userId ||
        oldWidget.communityRepository != widget.communityRepository ||
        oldWidget.session != widget.session) {
      _bindStream();
    }
  }

  @override
  void dispose() {
    widget.session.removeListener(_handleSessionChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CommunitySessionGate(
      session: widget.session,
      ownerId: widget.userId,
      title: '내가 쓴 댓글',
      builder: (context, _) => Scaffold(
        backgroundColor: const Color(0xffF7F7F8),
        appBar: AppBar(
          title: const Text(
            '내가 쓴 댓글',
            style: TextStyle(
              color: blackColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          centerTitle: true,
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: const IconThemeData(color: blackColor),
        ),
        body: SafeArea(
          top: false,
          child: PageContentWidth(
            child: StreamBuilder<List<CommunityMyComment>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const _MyCommentSkeletonList();
                }

                if (snapshot.hasError) {
                  return const _MyCommentStateMessage(
                    icon: Icons.cloud_off_outlined,
                    message: '내 댓글을 불러오지 못했어요',
                  );
                }

                final comments = snapshot.data ?? const <CommunityMyComment>[];

                if (comments.isEmpty) {
                  return const _MyCommentStateMessage(
                    icon: Icons.mode_comment_outlined,
                    message: '아직 작성한 댓글이 없어요',
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                  itemCount: comments.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    return _MyCommentCard(
                      comment: comments[index],
                      onTap: () => _openPost(context, comments[index].postId),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  void _openPost(BuildContext context, String postId) {
    if (widget.session.value.userId != widget.userId) return;
    CommunityNavigation.openPost(
      context,
      session: widget.session,
      repository: widget.communityRepository,
      onLoginRequired: widget.onLoginRequired,
      postId: postId,
    );
  }
}

class _MyCommentCard extends StatelessWidget {
  const _MyCommentCard({
    required this.comment,
    required this.onTap,
  });

  final CommunityMyComment comment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: whiteColor,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: AppCard(
          showShadow: false,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: mainColor.withValues(alpha: 0.1),
                ),
                child: const Icon(
                  Icons.mode_comment_outlined,
                  color: mainColor,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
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
                      '${_formatDate(comment.createdAt)} 작성',
                      style: const TextStyle(
                        color: greyColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right,
                color: greyColor,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.year}.${_twoDigits(date.month)}.${_twoDigits(date.day)}';
  }

  String _twoDigits(int value) {
    return value.toString().padLeft(2, '0');
  }
}

class _MyCommentStateMessage extends StatelessWidget {
  const _MyCommentStateMessage({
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
          Icon(icon, color: greyColor, size: 28),
          const SizedBox(height: 10),
          Text(
            message,
            style: const TextStyle(
              color: greyColor,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _MyCommentSkeletonList extends StatelessWidget {
  const _MyCommentSkeletonList();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      itemCount: 4,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, __) {
        return AppCard(
          showShadow: false,
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xffEEEEEE),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 14,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xffEEEEEE),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 12,
                      width: 180,
                      decoration: BoxDecoration(
                        color: const Color(0xffEEEEEE),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
