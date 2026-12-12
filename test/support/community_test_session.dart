import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/models/session_state.dart';

ValueNotifier<SessionState> communitySession({
  String? userId = 'user',
  String? displayName = 'User',
  bool isAdmin = false,
}) {
  final notifier = ValueNotifier(SessionState(
    userId: userId,
    displayName: displayName,
    role: isAdmin ? 'admin' : 'user',
  ));
  addTearDown(notifier.dispose);
  return notifier;
}
