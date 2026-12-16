import 'package:luckez/models/app_notification.dart';

class NotificationDraft {
  const NotificationDraft({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    this.targetType,
    this.targetId,
    this.round,
    this.actorId,
    this.actorName,
  });

  final String id;
  final AppNotificationType type;
  final String title;
  final String message;
  final String? targetType;
  final String? targetId;
  final int? round;
  final String? actorId;
  final String? actorName;

  // 생성 시각은 저장소가 서버 타임스탬프로 추가합니다.
  Map<String, dynamic> toMap() => {
        'type': type.value,
        'title': title,
        'message': message,
        'targetType': targetType,
        'targetId': targetId,
        'round': round,
        'isRead': false,
        'readAt': null,
        if (actorId != null) 'actorId': actorId,
        if (actorName != null) 'actorName': actorName,
      };
}
