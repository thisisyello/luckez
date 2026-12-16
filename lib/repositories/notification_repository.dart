import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:luckez/models/app_notification.dart';
import 'package:luckez/models/lotto_result_status.dart';
import 'package:luckez/models/notification_draft.dart';
import 'package:luckez/services/notification_factory.dart';

class NotificationRepository {
  static const _factory = NotificationFactory();

  NotificationRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<List<AppNotification>> watchNotifications(
    String userId, {
    int limit = 50,
  }) {
    return _notificationsCollection(userId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => AppNotification.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Stream<int> watchUnreadCount(String userId) {
    return _notificationsCollection(userId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.size);
  }

  Future<void> create({
    required String userId,
    required String notificationId,
    required AppNotificationType type,
    required String title,
    required String message,
    String? targetType,
    String? targetId,
    int? round,
  }) =>
      _save(
          userId,
          NotificationDraft(
            id: notificationId,
            type: type,
            title: title,
            message: message,
            targetType: targetType,
            targetId: targetId,
            round: round,
          ));

  Future<void> _save(String userId, NotificationDraft draft) =>
      _notificationsCollection(userId).doc(draft.id).set(_creationData(draft));

  Map<String, dynamic> _creationData(NotificationDraft draft) => {
        ...draft.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      };

  String postCommentNotificationId({
    required String postId,
    required String commentId,
  }) =>
      _factory.postCommentNotificationId(postId: postId, commentId: commentId);

  String postLikeNotificationId({
    required String postId,
    required String likerUserId,
  }) =>
      _factory.postLikeNotificationId(postId: postId, likerUserId: likerUserId);

  DocumentReference<Map<String, dynamic>> notificationDocument({
    required String userId,
    required String notificationId,
  }) {
    return _notificationsCollection(userId).doc(notificationId);
  }

  void setPostCommentNotificationInTransaction({
    required Transaction transaction,
    required String postAuthorId,
    required String postId,
    required String commentId,
    required String commentAuthorId,
    required String commentAuthorName,
    required String commentContent,
  }) {
    if (postAuthorId == commentAuthorId) return;
    final draft = _factory.postComment(
      postId: postId,
      commentId: commentId,
      commentAuthorId: commentAuthorId,
      commentAuthorName: commentAuthorName,
      commentContent: commentContent,
    );
    transaction.set(
      notificationDocument(userId: postAuthorId, notificationId: draft.id),
      _creationData(draft),
    );
  }

  void setPostLikeNotificationInTransaction({
    required Transaction transaction,
    required String postAuthorId,
    required String postId,
    required String likerUserId,
    required String likerName,
  }) {
    if (postAuthorId == likerUserId) return;
    final draft = _factory.postLike(
      postId: postId,
      likerUserId: likerUserId,
      likerName: likerName,
    );
    transaction.set(
      notificationDocument(userId: postAuthorId, notificationId: draft.id),
      _creationData(draft),
    );
  }

  String winningResultNotificationId(int round) =>
      _factory.winningResultNotificationId(round);

  Future<void> createWinningResultNotification({
    required String userId,
    required int round,
    required int savedNumbersCount,
    required LottoResultStatus bestResultStatus,
  }) =>
      _save(
          userId,
          _factory.winningResult(
            round: round,
            savedNumbersCount: savedNumbersCount,
            bestResultStatus: bestResultStatus,
          ));

  Future<void> markAsRead({
    required String userId,
    required String notificationId,
  }) {
    return _notificationsCollection(userId).doc(notificationId).update({
      'isRead': true,
      'readAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markAllAsRead(String userId) async {
    final snapshot = await _notificationsCollection(userId)
        .where('isRead', isEqualTo: false)
        .get();

    if (snapshot.docs.isEmpty) {
      return;
    }

    final batch = _firestore.batch();
    final now = FieldValue.serverTimestamp();

    for (final doc in snapshot.docs) {
      batch.update(doc.reference, {
        'isRead': true,
        'readAt': now,
      });
    }

    await batch.commit();
  }

  CollectionReference<Map<String, dynamic>> _notificationsCollection(
    String userId,
  ) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications');
  }
}
