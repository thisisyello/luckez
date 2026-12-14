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
  late Stream<List<AppNotification>> _stream;
  String? _boundUserId;

  @override
  void initState() {
    super.initState();
    _bindStream();
    widget.session.addListener(_handleSessionChange);
  }

  void _bindStream() {
    _stream = widget.notificationRepository.watchNotifications(widget.userId);
    _boundUserId = widget.session.value.userId;
  }

  void _handleSessionChange() {
    final currentId = widget.session.value.userId;
    if (_boundUserId != currentId) {
      _boundUserId = currentId;
      if (currentId == widget.userId) _bindStream();
    }
  }

  @override
  void didUpdateWidget(NotificationPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session) {
      oldWidget.session.removeListener(_handleSessionChange);
      widget.session.addListener(_handleSessionChange);
    }
    if (oldWidget.userId != widget.userId ||
        oldWidget.notificationRepository != widget.notificationRepository ||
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
      title: '알림',
      builder: (context, _) => Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          title: const Text(
            '알림',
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
            TextButton(
              onPressed: () => _markAllAsRead(context),
              child: const Text(
                '전체 읽음',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          top: false,
          child: PageContentWidth(
            child: StreamBuilder<List<AppNotification>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const NotificationSkeletonList();
                }

                if (snapshot.hasError) {
                  return const NotificationStateMessage(
                    icon: Icons.cloud_off_outlined,
                    message: '알림을 불러오지 못했어요',
                  );
                }

                final notifications =
                    snapshot.data ?? const <AppNotification>[];

                if (notifications.isEmpty) {
                  return const NotificationStateMessage(
                    icon: Icons.notifications_none,
                    message: '아직 알림이 없어요',
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                  itemCount: notifications.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final notification = notifications[index];

                    return NotificationCard(
                      notification: notification,
                      onTap: () => _handleNotificationTap(
                        context,
                        notification,
                      ),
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

  Future<void> _handleNotificationTap(
    BuildContext context,
    AppNotification notification,
  ) async {
    if (widget.session.value.userId != widget.userId) return;
    if (!notification.isRead) {
      try {
        await widget.notificationRepository.markAsRead(
          userId: widget.userId,
          notificationId: notification.id,
        );
      } catch (_) {
        if (!context.mounted || widget.session.value.userId != widget.userId) {
          return;
        }

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('알림 처리에 실패했어요'),
            duration: Duration(seconds: 1),
          ),
        );
        return;
      }
    }

    if (!context.mounted || widget.session.value.userId != widget.userId) {
      return;
    }

    await _openNotificationTarget(context, notification);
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

  Future<void> _markAllAsRead(BuildContext context) async {
    if (widget.session.value.userId != widget.userId) return;
    try {
      await widget.notificationRepository.markAllAsRead(widget.userId);
    } catch (_) {
      if (!context.mounted || widget.session.value.userId != widget.userId) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('전체 읽음 처리에 실패했어요'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }
}
