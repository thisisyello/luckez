import 'package:flutter/material.dart';
import 'package:luckez/models/app_notification.dart';
import 'package:flutter/foundation.dart';
import 'package:luckez/models/session_state.dart';
import 'package:luckez/navigation/community_navigation.dart';
import 'package:luckez/widgets/community/community_session_gate.dart';
import 'package:luckez/repositories/community_repository.dart';
import 'package:luckez/repositories/notification_repository.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/theme/app_layout.dart';
import 'package:luckez/widgets/notifications/notification_card.dart';
import 'package:luckez/widgets/notifications/notification_skeleton_list.dart';
import 'package:luckez/widgets/notifications/notification_state_message.dart';

import 'package:luckez/controllers/notification_list_controller.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({
    super.key,
    required this.userId,
    required this.session,
    required this.notificationRepository,
    required this.communityRepository,
    required this.onLoginRequired,
    required this.onSavedNumberNotificationPressed,
  });

  final String userId;
  final ValueListenable<SessionState> session;
  final NotificationRepository notificationRepository;
  final CommunityRepository communityRepository;
  final VoidCallback onLoginRequired;
  final VoidCallback onSavedNumberNotificationPressed;

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  late NotificationListController _controller;
  String? _sessionUserId;
  String? _openingNotificationId;
  int _actionGeneration = 0;

  @override
  void initState() {
    super.initState();
    _controller =
        NotificationListController(repository: widget.notificationRepository);
    _syncSession();
    widget.session.addListener(_syncSession);
  }

  void _syncSession() {
    final currentId = widget.session.value.userId;
    if (_sessionUserId != currentId) {
      _sessionUserId = currentId;
      _actionGeneration++;
      _openingNotificationId = null;
    }
    _controller.bindUser(currentId == widget.userId ? currentId : null);
  }

  @override
  void didUpdateWidget(NotificationPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session) {
      oldWidget.session.removeListener(_syncSession);
      widget.session.addListener(_syncSession);
    }
    if (oldWidget.userId != widget.userId ||
        oldWidget.notificationRepository != widget.notificationRepository ||
        oldWidget.session != widget.session) {
      _actionGeneration++;
      _openingNotificationId = null;
      if (oldWidget.notificationRepository != widget.notificationRepository) {
        _controller.dispose();
        _controller = NotificationListController(
            repository: widget.notificationRepository);
      }
      _syncSession();
    }
  }

  @override
  void dispose() {
    widget.session.removeListener(_syncSession);
    _controller.dispose();
    super.dispose();
  }

  bool _isCurrentAction(
          int generation, NotificationListController controller) =>
      mounted &&
      generation == _actionGeneration &&
      identical(controller, _controller) &&
      widget.session.value.userId == widget.userId;

  void _showMessage(String message) {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 1)),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => CommunitySessionGate(
          session: widget.session,
          ownerId: widget.userId,
          title: '알림',
          builder: (context, _) => Scaffold(
            backgroundColor: backgroundColor,
            appBar: AppBar(
              title: const Text('알림',
                  style: TextStyle(
                      color: blackColor, fontWeight: FontWeight.w800)),
              centerTitle: true,
              backgroundColor: Colors.transparent,
              elevation: 0,
              iconTheme: const IconThemeData(color: blackColor),
              actions: [
                TextButton(
                  onPressed: _controller.isMarkingAll ||
                          _controller.hasPendingReads ||
                          _openingNotificationId != null
                      ? null
                      : _markAllAsRead,
                  child: Text(_controller.isMarkingAll ? '처리 중' : '전체 읽음',
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 8),
              ],
            ),
            body: SafeArea(
                top: false, child: PageContentWidth(child: _buildList())),
          ),
        ),
      );

  Widget _buildList() {
    if (_controller.isLoading) return const NotificationSkeletonList();
    if (_controller.hasError) {
      return const NotificationStateMessage(
          icon: Icons.cloud_off_outlined, message: '알림을 불러오지 못했어요');
    }
    final notifications = _controller.notifications;
    if (notifications.isEmpty) {
      return const NotificationStateMessage(
          icon: Icons.notifications_none, message: '아직 알림이 없어요');
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      itemCount: notifications.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, index) {
        final notification = notifications[index];
        return NotificationCard(
          key: ValueKey(notification.id),
          notification: notification,
          enabled: _openingNotificationId == null && !_controller.isMarkingAll,
          isLoading: _openingNotificationId == notification.id,
          onTap: () => _handleNotificationTap(notification),
        );
      },
    );
  }

  Future<void> _handleNotificationTap(AppNotification notification) async {
    if (!mounted ||
        widget.session.value.userId != widget.userId ||
        _openingNotificationId != null ||
        _controller.isMarkingAll ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final generation = _actionGeneration;
    final controller = _controller;
    setState(() => _openingNotificationId = notification.id);
    try {
      final read = await controller.markAsRead(notification.id);
      if (!mounted ||
          !_isCurrentAction(generation, controller) ||
          !read ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      await _openNotificationTarget(context, notification);
    } catch (_) {
      if (_isCurrentAction(generation, controller)) {
        _showMessage('알림 처리에 실패했어요');
      }
    } finally {
      if (_isCurrentAction(generation, controller)) {
        setState(() => _openingNotificationId = null);
      }
    }
  }

  Future<void> _openNotificationTarget(
    BuildContext context,
    AppNotification notification,
  ) async {
    if (notification.targetType == AppNotificationTargetType.savedNumber) {
      widget.onSavedNumberNotificationPressed();
      return;
    }

    if (notification.targetType != AppNotificationTargetType.communityPost ||
        notification.targetId == null ||
        notification.targetId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('연결 화면은 준비 중이에요'),
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }

    await CommunityNavigation.openPost(
      context,
      session: widget.session,
      repository: widget.communityRepository,
      onLoginRequired: widget.onLoginRequired,
      postId: notification.targetId!,
    );
  }

  Future<void> _markAllAsRead() async {
    if (!mounted ||
        widget.session.value.userId != widget.userId ||
        _openingNotificationId != null) {
      return;
    }
    final generation = _actionGeneration;
    final controller = _controller;
    try {
      await controller.markAllAsRead();
    } catch (_) {
      if (_isCurrentAction(generation, controller)) {
        _showMessage('전체 읽음 처리에 실패했어요');
      }
    }
  }
}
