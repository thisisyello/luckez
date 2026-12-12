import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/services/community_permission_policy.dart';

void main() {
  const policy = CommunityPermissionPolicy();

  for (final userId in <String?>[null, '', 'author', 'other']) {
    final loggedIn = userId != null && userId.isNotEmpty;
    test('Interactions require a signed-in user: $userId', () {
      expect(policy.canInteract(userId), loggedIn);
    });
    for (final admin in [false, true]) {
      test('Edit remains author-only: user $userId, admin $admin', () {
        expect(policy.canEdit(userId: userId, authorId: 'author'),
            userId == 'author');
      });
      test('Deletion is allowed for signed-in author or admin: $userId, $admin',
          () {
        expect(
            policy.canDelete(
                userId: userId, authorId: 'author', isAdmin: admin),
            loggedIn && (admin || userId == 'author'));
      });
    }
  }

  test('Empty author data never grants guest ownership', () {
    expect(policy.canEdit(userId: '', authorId: ''), isFalse);
    expect(policy.canDelete(userId: '', authorId: '', isAdmin: false), isFalse);
  });

  test('User identifiers are compared exactly without trimming', () {
    expect(policy.canEdit(userId: ' author ', authorId: 'author'), isFalse);
  });
}
