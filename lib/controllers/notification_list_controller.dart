import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:luckez/models/app_notification.dart';
import 'package:luckez/repositories/notification_repository.dart';

class NotificationListController extends ChangeNotifier {
  NotificationListController({required NotificationRepository repository})
      : _repository = repository;

  final NotificationRepository _repository;
  StreamSubscription<List<AppNotification>>? _subscription;
  List<AppNotification> _notifications = const [];
  final _pendingReads = <String>{};
  String? _userId;
  int _generation = 0;
  bool _isDisposed = false;
  bool _isLoading = false;
  bool _hasError = false;
  bool _isMarkingAll = false;

  List<AppNotification> get notifications => _notifications;
  bool get isLoading => _isLoading;
  bool get hasError => _hasError;
  bool get isMarkingAll => _isMarkingAll;
  bool get hasPendingReads => _pendingReads.isNotEmpty;
  bool isMarkingRead(String id) => _pendingReads.contains(id);

  void bindUser(String? userId) {
    if (_isDisposed || _userId == userId) return;
    final generation = ++_generation;
    _subscription?.cancel();
    _subscription = null;
    _userId = userId;
    _notifications = const [];
    _pendingReads.clear();
    _isMarkingAll = false;
    _hasError = false;
    _isLoading = userId != null;
    notifyListeners();
    if (userId == null) return;

    try {
      _subscription = _repository.watchNotifications(userId).listen(
            (items) {
              if (!_isCurrent(generation)) return;
              _notifications = List.unmodifiable(items);
              _isLoading = false;
              _hasError = false;
              notifyListeners();
            },
            onError: (Object error) => _handleLoadError(generation),
            onDone: () {
              if (_isCurrent(generation) && _isLoading) {
                _isLoading = false;
                notifyListeners();
              }
            },
          );
    } catch (_) {
      _handleLoadError(generation);
    }
  }

  void _handleLoadError(int generation) {
    if (!_isCurrent(generation)) return;
    _notifications = const [];
    _isLoading = false;
    _hasError = true;
    notifyListeners();
  }

  Future<bool> markAsRead(String notificationId) async {
    final userId = _userId;
    if (_isDisposed ||
        userId == null ||
        _isMarkingAll ||
        _pendingReads.contains(notificationId)) {
      return false;
    }
    if (_notifications
        .any((item) => item.id == notificationId && item.isRead)) {
      return true;
    }
    final generation = _generation;
    _pendingReads.add(notificationId);
    notifyListeners();
    try {
      await _repository.markAsRead(
          userId: userId, notificationId: notificationId);
      return _isCurrent(generation);
    } catch (_) {
      if (!_isCurrent(generation)) return false;
      rethrow;
    } finally {
      if (_isCurrent(generation)) {
        _pendingReads.remove(notificationId);
        notifyListeners();
      }
    }
  }

  Future<bool> markAllAsRead() async {
    final userId = _userId;
    if (_isDisposed || userId == null || _isMarkingAll || hasPendingReads) {
      return false;
    }
    final generation = _generation;
    _isMarkingAll = true;
    notifyListeners();
    try {
      // 최근 목록 50개와 별개로 저장소가 전체 미읽음 범위를 처리합니다.
      await _repository.markAllAsRead(userId);
      return _isCurrent(generation);
    } catch (_) {
      if (!_isCurrent(generation)) return false;
      rethrow;
    } finally {
      if (_isCurrent(generation)) {
        _isMarkingAll = false;
        notifyListeners();
      }
    }
  }

  bool _isCurrent(int generation) => !_isDisposed && generation == _generation;

  @override
  void dispose() {
    _isDisposed = true;
    _subscription?.cancel();
    super.dispose();
  }
}
