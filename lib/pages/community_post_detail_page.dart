import 'package:flutter/material.dart';
import 'package:luckez/models/community_comment.dart';
import 'package:luckez/models/community_post.dart';
import 'package:luckez/models/community_report.dart';
import 'package:luckez/pages/community_post_editor_page.dart';
import 'package:luckez/repositories/community_repository.dart';
import 'package:luckez/services/community_input_validator.dart';
import 'package:luckez/services/community_permission_policy.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/theme/app_layout.dart';
import 'package:luckez/widgets/community/post_content_card.dart';
import 'package:luckez/widgets/community/comment_input.dart';
import 'package:luckez/widgets/community/comment_tile.dart';
import 'package:luckez/widgets/community/comment_section.dart';
import 'package:luckez/widgets/community/community_report_dialog.dart';
import 'package:luckez/widgets/community/comment_edit_dialog.dart';
import 'package:luckez/widgets/community/delete_confirmation_dialog.dart';

class CommunityPostDetailPage extends StatefulWidget {
  const CommunityPostDetailPage({
    super.key,
    required this.post,
    required this.currentUserId,
    required this.currentUserName,
    required this.isAdmin,
    required this.onLoginRequired,
    required this.communityRepository,
  });

  final CommunityPost post;
  final String? currentUserId;
  final String? currentUserName;
  final bool isAdmin;
  final VoidCallback onLoginRequired;
  final CommunityRepository communityRepository;

  @override
  State<CommunityPostDetailPage> createState() =>
      _CommunityPostDetailPageState();
}

class _CommunityPostDetailPageState extends State<CommunityPostDetailPage> {
  static const _validator = CommunityInputValidator();
  static const _permissions = CommunityPermissionPolicy();
  final _commentController = TextEditingController();
  late CommunityPost _post;
  late int _likeCount;
  late Stream<List<CommunityComment>> _commentsStream;
  late Stream<bool> _isLikedStream;
  bool _isSubmittingComment = false;

  @override
  void initState() {
    super.initState();
    _post = widget.post;
    _likeCount = widget.post.likeCount;
    _commentsStream = widget.communityRepository.watchComments(_post.id);
    _watchPostLike();
  }

  void _watchPostLike() {
    _isLikedStream = widget.communityRepository.watchPostLike(
      postId: _post.id,
      userId: widget.currentUserId,
    );
  }

  @override
  void didUpdateWidget(CommunityPostDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final postChanged = oldWidget.post.id != widget.post.id;
    final repositoryChanged =
        oldWidget.communityRepository != widget.communityRepository;
    if (postChanged) {
      _post = widget.post;
      _likeCount = widget.post.likeCount;
      _commentController.clear();
    }
    if (postChanged || repositoryChanged) {
      _commentsStream = widget.communityRepository.watchComments(_post.id);
    }
    if (postChanged ||
        repositoryChanged ||
        oldWidget.currentUserId != widget.currentUserId) {
      _watchPostLike();
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF7F7F8),
      appBar: AppBar(
        title: const Text(
          '게시글',
          style: TextStyle(
            color: blackColor,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: blackColor),
        actions: [
          if (_canEditPost)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: _openPostEditor,
            ),
          IconButton(
            icon: const Icon(Icons.flag_outlined),
            onPressed: () => _openReportDialog(
              targetType: CommunityReportTargetType.post,
              targetId: _post.id,
              postId: _post.id,
            ),
          ),
          if (_canDeletePost)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _confirmDelete(context),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: PageContentWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              PostContentCard(
                post: _post,
                formattedDate: _formatFullDate(_post.createdAt),
                isLikedStream: _isLikedStream,
                likeCount: _likeCount,
                onToggleLike: _toggleLike,
              ),
              const SizedBox(height: 14),
              StreamBuilder<List<CommunityComment>>(
                key: ValueKey(_post.id),
                stream: _commentsStream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const CommentSectionSkeleton();
                  }

                  if (snapshot.hasError) {
                    return CommentSection(
                      count: widget.post.commentCount,
                      child: const CommentStateMessage(
                        icon: Icons.cloud_off_outlined,
                        message: '댓글을 불러오지 못했어요',
                      ),
                    );
                  }

                  final comments = snapshot.data ?? const <CommunityComment>[];

                  return CommentSection(
                    count: comments.length,
                    child: Column(
                      children: [
                        CommentInput(
                          controller: _commentController,
                          isLoggedIn:
                              _permissions.canInteract(widget.currentUserId),
                          isSubmitting: _isSubmittingComment,
                          onLoginRequired: widget.onLoginRequired,
                          onSubmit: _submitComment,
                        ),
                        const SizedBox(height: 14),
                        if (comments.isEmpty)
                          const CommentStateMessage(
                            icon: Icons.mode_comment_outlined,
                            message: '아직 댓글이 없어요',
                          )
                        else
                          ...comments.map(
                            (comment) => CommentTile(
                              comment: comment,
                              canEdit: _canEditComment(comment),
                              canDelete: _canDeleteComment(comment),
                              formattedDate: _formatRelativeDate(
                                comment.createdAt,
                              ),
                              onEdit: () => _openCommentEditDialog(comment),
                              onDelete: () => _confirmDeleteComment(comment),
                              onReport: () => _openReportDialog(
                                targetType: CommunityReportTargetType.comment,
                                targetId: comment.id,
                                postId: _post.id,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _toggleLike(bool isLiked) async {
    final userId = widget.currentUserId;
    if (!_permissions.canInteract(userId)) {
      widget.onLoginRequired();
      return;
    }
    final previousCount = _likeCount;

    setState(() {
      _likeCount = (_likeCount + (isLiked ? -1 : 1)).clamp(0, 1 << 31);
    });

    try {
      await widget.communityRepository.togglePostLike(
        postId: _post.id,
        userId: userId!,
        userName: widget.currentUserName ?? '익명',
      );
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _likeCount = previousCount;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('좋아요 처리에 실패했어요'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  bool get _canEditPost {
    return _permissions.canEdit(
        userId: widget.currentUserId, authorId: _post.authorId);
  }

  bool get _canDeletePost {
    return _permissions.canDelete(
      userId: widget.currentUserId,
      authorId: _post.authorId,
      isAdmin: widget.isAdmin,
    );
  }

  bool _canEditComment(CommunityComment comment) {
    return _permissions.canEdit(
        userId: widget.currentUserId, authorId: comment.authorId);
  }

  bool _canDeleteComment(CommunityComment comment) {
    return _permissions.canDelete(
      userId: widget.currentUserId,
      authorId: comment.authorId,
      isAdmin: widget.isAdmin,
    );
  }

  Future<void> _openReportDialog({
    required String targetType,
    required String targetId,
    required String postId,
  }) async {
    if (!_permissions.canInteract(widget.currentUserId)) {
      widget.onLoginRequired();
      return;
    }

    final report = await showDialog<CommunityReportDialogResult>(
      context: context,
      builder: (_) => const CommunityReportDialog(),
    );

    if (report == null ||
        !mounted ||
        !_permissions.canInteract(widget.currentUserId)) {
      return;
    }

    try {
      await widget.communityRepository.createReport(
        targetType: targetType,
        targetId: targetId,
        postId: postId,
        reporterId: widget.currentUserId!,
        reason: report.reason.value,
        description: report.description,
      );
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('신고 등록에 실패했어요'),
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('신고가 접수됐어요'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  Future<void> _openPostEditor() async {
    if (!_canEditPost) {
      return;
    }

    final result = await Navigator.of(context).push<CommunityPostEditorResult>(
      MaterialPageRoute(
        builder: (_) => CommunityPostEditorPage(
          initialTitle: _post.title,
          initialContent: _post.content,
          appBarTitle: '글 수정',
          submitLabel: '수정',
          savingLabel: '수정 중',
          onSubmit: ({required title, required content}) async {
            if (!mounted || !_canEditPost) {
              throw StateError('Post edit is not allowed.');
            }
            await widget.communityRepository.updatePost(
              postId: _post.id,
              title: title,
              content: content,
            );
          },
        ),
      ),
    );

    if (!mounted || result == null) {
      return;
    }

    setState(() {
      _post = _post.copyWith(
        title: result.title,
        content: result.content,
        updatedAt: DateTime.now(),
      );
    });
  }

  Future<void> _openCommentEditDialog(CommunityComment comment) async {
    if (!_canEditComment(comment)) {
      return;
    }

    final updatedContent = await showDialog<String>(
      context: context,
      builder: (_) => CommentEditDialog(initialContent: comment.content),
    );

    if (!mounted || !_canEditComment(comment)) return;
    final content = updatedContent?.trim();

    if (content == null ||
        _validator.validateComment(content) != null ||
        content == comment.content) {
      return;
    }

    try {
      await widget.communityRepository.updateComment(
        postId: _post.id,
        commentId: comment.id,
        content: content,
        authorId: comment.authorId,
      );
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('댓글 수정에 실패했어요'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  Future<void> _submitComment() async {
    final content = _commentController.text.trim();

    if (!_permissions.canInteract(widget.currentUserId)) {
      widget.onLoginRequired();
      return;
    }

    if (_validator.validateComment(content) != null || _isSubmittingComment) {
      return;
    }

    setState(() {
      _isSubmittingComment = true;
    });

    try {
      await widget.communityRepository.createComment(
        postId: _post.id,
        content: content,
        authorId: widget.currentUserId!,
        authorName: widget.currentUserName ?? '익명',
      );
      _commentController.clear();
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('댓글 등록에 실패했어요'),
          duration: Duration(seconds: 1),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmittingComment = false;
        });
      }
    }
  }

  Future<void> _confirmDeleteComment(CommunityComment comment) async {
    if (!_canDeleteComment(comment)) return;
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (_) => const DeleteConfirmationDialog(
        title: '댓글을 삭제할까요?',
        message: '삭제한 댓글은 목록에서 보이지 않아요.',
      ),
    );

    if (shouldDelete != true || !mounted || !_canDeleteComment(comment)) {
      return;
    }

    try {
      await widget.communityRepository.deleteComment(
        postId: _post.id,
        commentId: comment.id,
      );
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('댓글 삭제에 실패했어요'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    if (!_canDeletePost) return;
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (_) => const DeleteConfirmationDialog(
        title: '게시글을 삭제할까요?',
        message: '삭제한 글은 목록에서 보이지 않아요.',
      ),
    );

    if (shouldDelete != true || !context.mounted || !_canDeletePost) {
      return;
    }

    try {
      await widget.communityRepository.deletePost(_post.id);
    } catch (_) {
      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('게시글 삭제에 실패했어요'),
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }

    if (!context.mounted) {
      return;
    }

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('게시글을 삭제했어요'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  String _formatFullDate(DateTime date) {
    return '${date.year}.${_twoDigits(date.month)}.${_twoDigits(date.day)} ${_twoDigits(date.hour)}:${_twoDigits(date.minute)}';
  }

  String _formatRelativeDate(DateTime date) {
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
}
