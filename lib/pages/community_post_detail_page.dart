import 'dart:async';

import 'package:flutter/material.dart';
import 'package:luckez/models/community_comment.dart';
import 'package:luckez/models/community_post.dart';
import 'package:luckez/models/community_report.dart';
import 'package:flutter/foundation.dart';
import 'package:luckez/models/session_state.dart';
import 'package:luckez/navigation/community_editor_navigation.dart';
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

class CommunityPostDetailPage extends StatelessWidget {
  const CommunityPostDetailPage({
    super.key,
    required this.post,
    required this.session,
    required this.onLoginRequired,
    required this.communityRepository,
  });

  final CommunityPost post;
  final ValueListenable<SessionState> session;
  final VoidCallback onLoginRequired;
  final CommunityRepository communityRepository;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<SessionState>(
        valueListenable: session,
        builder: (_, state, __) => _CommunityPostDetailContent(
          post: post,
          session: session,
          currentUserId: state.userId,
          currentUserName: state.displayName,
          onLoginRequired: onLoginRequired,
          communityRepository: communityRepository,
        ),
      );
}

class _CommunityPostDetailContent extends StatefulWidget {
  const _CommunityPostDetailContent({
    required this.session,
    required this.post,
    required this.currentUserId,
    required this.currentUserName,
    required this.onLoginRequired,
    required this.communityRepository,
  });

  final CommunityPost post;
  final ValueListenable<SessionState> session;
  final String? currentUserId;
  final String? currentUserName;
  final VoidCallback onLoginRequired;
  final CommunityRepository communityRepository;

  @override
  State<_CommunityPostDetailContent> createState() =>
      _CommunityPostDetailPageState();
}

class _CommunityPostDetailPageState extends State<_CommunityPostDetailContent> {
  static const _validator = CommunityInputValidator();
  static const _permissions = CommunityPermissionPolicy();
  final _commentController = TextEditingController();
  late CommunityPost _post;
  late int _likeCount;
  late int _viewCount;
  late Stream<List<CommunityComment>> _commentsStream;
  late Stream<bool> _isLikedStream;
  final _pendingActions = <String>{};
  int _operationGeneration = 0;
  int _viewEntryGeneration = 0;

  bool _isPending(String key) => _pendingActions.contains(key);

  int? _beginAction(String key) {
    if (!mounted ||
        widget.session.value.userId != widget.currentUserId ||
        _isPending(key) ||
        _isPending('post-delete') ||
        (key == 'post-delete' && _pendingActions.isNotEmpty)) {
      return null;
    }
    setState(() => _pendingActions.add(key));
    return _operationGeneration;
  }

  bool _isCurrentAction(int generation) =>
      mounted &&
      generation == _operationGeneration &&
      widget.session.value.userId == widget.currentUserId;

  void _ensureCurrentAction(int generation) {
    if (!_isCurrentAction(generation)) {
      throw StateError('Community action context has changed.');
    }
  }

  void _endAction(String key, int generation) {
    if (_isCurrentAction(generation)) {
      setState(() => _pendingActions.remove(key));
    }
  }

  void _showActionMessage(String message) {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 1)),
    );
  }

  @override
  void initState() {
    super.initState();
    _post = widget.post;
    _likeCount = widget.post.likeCount;
    _viewCount = widget.post.viewCount;
    _commentsStream = widget.communityRepository.watchComments(_post.id);
    _watchPostLike();
    _scheduleViewCount();
  }

  void _scheduleViewCount() {
    final generation = ++_viewEntryGeneration;
    // 리빌드가 아니라 상세 화면이 처음 표시된 시점에만 집계합니다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          generation != _viewEntryGeneration ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      unawaited(_recordView());
    });
  }

  Future<void> _recordView() async {
    if (_post.isDeleted || widget.session.value.userId == _post.authorId) {
      return;
    }
    final generation = _viewEntryGeneration;
    final repository = widget.communityRepository;
    try {
      await repository.incrementPostViewCount(_post.id);
      if (mounted &&
          generation == _viewEntryGeneration &&
          identical(repository, widget.communityRepository)) {
        setState(() => _viewCount++);
      }
    } catch (_) {
      // 조회수 저장 실패는 본문 표시나 다른 사용자 작업을 막지 않습니다.
    }
  }

  void _watchPostLike() {
    _isLikedStream = widget.communityRepository.watchPostLike(
      postId: _post.id,
      userId: widget.currentUserId,
    );
  }

  @override
  void didUpdateWidget(_CommunityPostDetailContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    final postChanged = oldWidget.post.id != widget.post.id;
    final repositoryChanged =
        oldWidget.communityRepository != widget.communityRepository;
    final userChanged = oldWidget.currentUserId != widget.currentUserId;
    if (postChanged || userChanged || repositoryChanged) {
      // 이전 화면이나 계정에서 시작한 요청의 완료가 새 상태를 덮어쓰지 않게 합니다.
      _operationGeneration++;
      _pendingActions.clear();
      _likeCount = widget.post.likeCount;
    }
    if (postChanged || userChanged) _commentController.clear();
    if (postChanged) {
      _post = widget.post;
      _viewCount = widget.post.viewCount;
      _scheduleViewCount();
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
              onPressed: _pendingActions.isEmpty ? _openPostEditor : null,
            ),
          IconButton(
            icon: const Icon(Icons.flag_outlined),
            onPressed: _pendingActions.isNotEmpty
                ? null
                : () => _openReportDialog(
                      targetType: CommunityReportTargetType.post,
                      targetId: _post.id,
                      postId: _post.id,
                    ),
          ),
          if (_canDeletePost)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: _pendingActions.isEmpty ? _confirmDelete : null,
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
                viewCount: _viewCount,
                onToggleLike: _toggleLike,
                isTogglingLike: _isPending('like'),
                enabled: !_isPending('post-delete'),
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
                          isSubmitting: _isPending('comment-create'),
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
                              enabled: !_isPending('comment:${comment.id}') &&
                                  !_isPending('post-delete'),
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
    final generation = _beginAction('like');
    if (generation == null) return;
    final previousCount = _likeCount;
    final repository = widget.communityRepository;
    final postId = _post.id;
    final userName = widget.session.value.displayName ?? '익명';
    setState(() {
      _likeCount = (_likeCount + (isLiked ? -1 : 1)).clamp(0, 1 << 31);
    });
    try {
      await repository.togglePostLike(
          postId: postId, userId: userId!, userName: userName);
    } catch (_) {
      if (_isCurrentAction(generation)) {
        setState(() => _likeCount = previousCount);
        _showActionMessage('좋아요 처리에 실패했어요');
      }
    } finally {
      _endAction('like', generation);
    }
  }

  bool get _canEditPost {
    return _permissions.canEdit(
        userId: widget.session.value.userId, authorId: _post.authorId);
  }

  bool get _canDeletePost {
    return _permissions.canDelete(
      userId: widget.session.value.userId,
      authorId: _post.authorId,
      isAdmin: widget.session.value.isAdmin,
    );
  }

  bool _canEditComment(CommunityComment comment) {
    return _permissions.canEdit(
        userId: widget.session.value.userId, authorId: comment.authorId);
  }

  bool _canDeleteComment(CommunityComment comment) {
    return _permissions.canDelete(
      userId: widget.session.value.userId,
      authorId: comment.authorId,
      isAdmin: widget.session.value.isAdmin,
    );
  }

  Future<void> _openReportDialog({
    required String targetType,
    required String targetId,
    required String postId,
  }) async {
    final userId = widget.currentUserId;
    if (!_permissions.canInteract(userId)) {
      widget.onLoginRequired();
      return;
    }
    final generation = _beginAction('report');
    if (generation == null) return;
    final repository = widget.communityRepository;
    try {
      final report = await showDialog<CommunityReportDialogResult>(
        context: context,
        builder: (_) => CommunityReportDialog(
          onSubmit: (report) async {
            _ensureCurrentAction(generation);
            await repository.createReport(
              targetType: targetType,
              targetId: targetId,
              postId: postId,
              reporterId: userId!,
              reason: report.reason.value,
              description: report.description,
            );
            _ensureCurrentAction(generation);
          },
        ),
      );
      if (_isCurrentAction(generation) && report != null) {
        _showActionMessage('신고가 접수됐어요');
      }
    } finally {
      _endAction('report', generation);
    }
  }

  Future<void> _openPostEditor() async {
    if (!_canEditPost) return;
    final generation = _beginAction('post-edit');
    if (generation == null) return;
    final post = _post;
    final repository = widget.communityRepository;
    try {
      final result = await CommunityEditorNavigation.open(
        context,
        post: post,
        onSubmit: ({required title, required content}) async {
          _ensureCurrentAction(generation);
          if (!_canEditPost) throw StateError('Post edit is not allowed.');
          await repository.updatePost(
              postId: post.id, title: title, content: content);
          _ensureCurrentAction(generation);
        },
      );
      if (!_isCurrentAction(generation) || result == null) return;
      setState(() {
        _post = _post.copyWith(
          title: result.title,
          content: result.content,
          updatedAt: DateTime.now(),
        );
      });
    } finally {
      _endAction('post-edit', generation);
    }
  }

  Future<void> _openCommentEditDialog(CommunityComment comment) async {
    if (!_canEditComment(comment)) return;
    final key = 'comment:${comment.id}';
    final generation = _beginAction(key);
    if (generation == null) return;
    final postId = _post.id;
    final repository = widget.communityRepository;
    try {
      await showDialog<String>(
        context: context,
        builder: (_) => CommentEditDialog(
          initialContent: comment.content,
          onSubmit: (content) async {
            _ensureCurrentAction(generation);
            if (!_canEditComment(comment)) {
              throw StateError('Comment edit is not allowed.');
            }
            if (_validator.validateComment(content) != null ||
                content == comment.content) {
              return;
            }
            await repository.updateComment(
              postId: postId,
              commentId: comment.id,
              content: content,
              authorId: comment.authorId,
            );
            _ensureCurrentAction(generation);
          },
        ),
      );
    } finally {
      _endAction(key, generation);
    }
  }

  Future<void> _submitComment() async {
    final draft = _commentController.text;
    final content = draft.trim();
    final userId = widget.currentUserId;
    if (!_permissions.canInteract(userId)) {
      widget.onLoginRequired();
      return;
    }
    if (_validator.validateComment(content) != null) return;
    final generation = _beginAction('comment-create');
    if (generation == null) return;
    final postId = _post.id;
    final repository = widget.communityRepository;
    final userName = widget.session.value.displayName ?? '익명';
    try {
      await repository.createComment(
        postId: postId,
        content: content,
        authorId: userId!,
        authorName: userName,
      );
      // 전송 중 작성한 다음 댓글이나 다른 화면의 입력은 지우지 않습니다.
      if (_isCurrentAction(generation) && _commentController.text == draft) {
        _commentController.clear();
      }
    } catch (_) {
      if (_isCurrentAction(generation)) _showActionMessage('댓글 등록에 실패했어요');
    } finally {
      _endAction('comment-create', generation);
    }
  }

  Future<void> _confirmDeleteComment(CommunityComment comment) async {
    if (!_canDeleteComment(comment)) return;
    final key = 'comment:${comment.id}';
    final generation = _beginAction(key);
    if (generation == null) return;
    final postId = _post.id;
    final repository = widget.communityRepository;
    try {
      await showDialog<bool>(
        context: context,
        builder: (_) => DeleteConfirmationDialog(
          title: '댓글을 삭제할까요?',
          message: '삭제한 댓글은 목록에서 보이지 않아요.',
          failureMessage: '댓글 삭제에 실패했어요',
          onConfirm: () async {
            _ensureCurrentAction(generation);
            if (!_canDeleteComment(comment)) {
              throw StateError('Comment deletion is not allowed.');
            }
            await repository.deleteComment(
                postId: postId, commentId: comment.id);
            _ensureCurrentAction(generation);
          },
        ),
      );
    } finally {
      _endAction(key, generation);
    }
  }

  Future<void> _confirmDelete() async {
    if (!_canDeletePost) return;
    final generation = _beginAction('post-delete');
    if (generation == null) return;
    final postId = _post.id;
    final repository = widget.communityRepository;
    try {
      final deleted = await showDialog<bool>(
        context: context,
        builder: (_) => DeleteConfirmationDialog(
          title: '게시글을 삭제할까요?',
          message: '삭제한 글은 목록에서 보이지 않아요.',
          failureMessage: '게시글 삭제에 실패했어요',
          onConfirm: () async {
            _ensureCurrentAction(generation);
            if (!_canDeletePost) {
              throw StateError('Post deletion is not allowed.');
            }
            await repository.deletePost(postId);
            _ensureCurrentAction(generation);
          },
        ),
      );
      if (!mounted ||
          !_isCurrentAction(generation) ||
          deleted != true ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(const SnackBar(
        content: Text('게시글을 삭제했어요'),
        duration: Duration(seconds: 1),
      ));
    } finally {
      _endAction('post-delete', generation);
    }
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
