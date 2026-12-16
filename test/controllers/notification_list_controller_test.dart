import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/controllers/notification_list_controller.dart';
import 'package:luckez/models/app_notification.dart';
import 'package:luckez/repositories/notification_repository.dart';

AppNotification _item({bool read = false}) => AppNotification(
      id: 'item',
      type: AppNotificationType.notice,
      title: 'Title',
      message: 'Body',
      createdAt: DateTime(2026, 1, 1),
      isRead: read,
    );

void main() {
  late _Repository repository;
  late NotificationListController controller;
  bool disposed = false;
  Future<void> flush() => Future<void>.delayed(Duration.zero);
  setUp(() {
    disposed = false;
    repository = _Repository();
    controller = NotificationListController(repository: repository);
  });
  tearDown(() async {
    if (!disposed) controller.dispose();
    for (final stream in repository.streams.values) {
      await stream.close();
    }
  });

  test('Signed out does not subscribe or write', () async {
    controller.bindUser(null);
    expect(repository.watches, isEmpty);
    expect(await controller.markAsRead('item'), isFalse);
    expect(await controller.markAllAsRead(), isFalse);
    expect(controller.notifications, isEmpty);
  });

  test('Same user binds once and list is immutable', () async {
    controller.bindUser('a');
    controller.bindUser('a');
    expect(controller.isLoading, isTrue);
    repository.stream('a').add([_item()]);
    await flush();
    expect(repository.watches, ['a']);
    expect(controller.isLoading, isFalse);
    expect(controller.notifications.length, 1);
    expect(() => controller.notifications.clear(), throwsUnsupportedError);
  });

  test(
      'Account switch cancels old subscription and clears old data immediately',
      () async {
    controller.bindUser('a');
    repository.stream('a').add([_item()]);
    await flush();
    controller.bindUser('b');
    expect(controller.notifications, isEmpty);
    expect(controller.isLoading, isTrue);
    expect(repository.stream('a').hasListener, isFalse);
    repository.stream('a').add([_item()]);
    repository.stream('b').add([]);
    await flush();
    expect(controller.notifications, isEmpty);
    expect(controller.isLoading, isFalse);
  });

  test('Loading error clears data and later events recover', () async {
    controller.bindUser('a');
    repository.stream('a').add([_item()]);
    await flush();
    repository.stream('a').addError(StateError('error'));
    await flush();
    expect(controller.hasError, isTrue);
    expect(controller.notifications, isEmpty);
    repository.stream('a').add([_item(read: true)]);
    await flush();
    expect(controller.hasError, isFalse);
    expect(controller.notifications.single.isRead, isTrue);
  });

  test('A stream closed without data stops loading', () async {
    controller.bindUser('a');
    await repository.stream('a').close();
    await flush();
    expect(controller.isLoading, isFalse);
    expect(controller.notifications, isEmpty);
  });

  test('Individual read blocks duplicate and bulk writes until finished',
      () async {
    controller.bindUser('a');
    final pending = repository.pendingRead = Completer<void>();
    final request = controller.markAsRead('item');
    expect(controller.isMarkingRead('item'), isTrue);
    expect(await controller.markAsRead('item'), isFalse);
    expect(await controller.markAllAsRead(), isFalse);
    expect(repository.reads, ['a:item']);
    expect(repository.bulkReads, isEmpty);
    pending.complete();
    expect(await request, isTrue);
    expect(controller.hasPendingReads, isFalse);
  });

  test('Individual read failure releases state and permits retry', () async {
    controller.bindUser('a');
    repository.pendingRead = Completer<void>();
    final request = controller.markAsRead('item');
    final assertion = expectLater(request, throwsStateError);
    repository.pendingRead!.completeError(StateError('error'));
    await assertion;
    expect(controller.hasPendingReads, isFalse);
    repository.pendingRead = null;
    expect(await controller.markAsRead('item'), isTrue);
    expect(repository.reads.length, 2);
  });

  test('Already read item skips a redundant write', () async {
    controller.bindUser('a');
    repository.stream('a').add([_item(read: true)]);
    await flush();
    expect(await controller.markAsRead('item'), isTrue);
    expect(repository.reads, isEmpty);
  });

  test(
      'Bulk read blocks duplicate and individual writes independently of list size',
      () async {
    controller.bindUser('a');
    repository.stream('a').add([_item(read: true)]);
    await flush();
    repository.pendingBulk = Completer<void>();
    final request = controller.markAllAsRead();
    expect(controller.isMarkingAll, isTrue);
    expect(await controller.markAllAsRead(), isFalse);
    expect(await controller.markAsRead('item'), isFalse);
    expect(repository.bulkReads, ['a']);
    repository.pendingBulk!.complete();
    expect(await request, isTrue);
    expect(controller.isMarkingAll, isFalse);
  });

  test('Bulk failure releases state and permits retry', () async {
    controller.bindUser('a');
    repository.pendingBulk = Completer<void>();
    final request = controller.markAllAsRead();
    final assertion = expectLater(request, throwsStateError);
    repository.pendingBulk!.completeError(StateError('error'));
    await assertion;
    expect(controller.isMarkingAll, isFalse);
    repository.pendingBulk = null;
    expect(await controller.markAllAsRead(), isTrue);
    expect(repository.bulkReads.length, 2);
  });

  for (final fails in [false, true]) {
    test('Late read cannot clear new-account pending state: failure $fails',
        () async {
      controller.bindUser('a');
      final old = repository.pendingRead = Completer<void>();
      final oldRequest = controller.markAsRead('item');
      controller.bindUser(null);
      expect(controller.hasPendingReads, isFalse);
      controller.bindUser('b');
      final current = repository.pendingRead = Completer<void>();
      final newRequest = controller.markAsRead('item');
      if (fails) {
        old.completeError(StateError('late error'));
      } else {
        old.complete();
      }
      expect(await oldRequest, isFalse);
      expect(controller.isMarkingRead('item'), isTrue);
      current.complete();
      expect(await newRequest, isTrue);
    });
  }

  test('Disposal cancels subscription and ignores pending completions',
      () async {
    controller.bindUser('a');
    repository.pendingBulk = Completer<void>();
    final request = controller.markAllAsRead();
    controller.dispose();
    disposed = true;
    expect(repository.stream('a').hasListener, isFalse);
    repository.pendingBulk!.complete();
    expect(await request, isFalse);
    expect(await controller.markAsRead('item'), isFalse);
    controller.bindUser('b');
    expect(repository.watches, ['a']);
  });
}

class _Repository implements NotificationRepository {
  final streams = <String, StreamController<List<AppNotification>>>{};
  final watches = <String>[];
  final reads = <String>[];
  final bulkReads = <String>[];
  Completer<void>? pendingRead;
  Completer<void>? pendingBulk;
  StreamController<List<AppNotification>> stream(String id) =>
      streams.putIfAbsent(
          id, () => StreamController<List<AppNotification>>.broadcast());

  @override
  Stream<List<AppNotification>> watchNotifications(String id,
      {int limit = 50}) {
    watches.add(id);
    return stream(id).stream;
  }

  @override
  Future<void> markAsRead(
      {required String userId, required String notificationId}) {
    reads.add('$userId:$notificationId');
    return pendingRead?.future ?? Future.value();
  }

  @override
  Future<void> markAllAsRead(String userId) {
    bulkReads.add(userId);
    return pendingBulk?.future ?? Future.value();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
