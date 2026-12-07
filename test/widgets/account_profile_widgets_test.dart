import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/widgets/account/account_activity_menu.dart';
import 'package:luckez/widgets/account/account_profile_card.dart';
import 'package:luckez/widgets/account/name_edit_dialog.dart';
import 'package:luckez/widgets/account/profile_avatar.dart';
import 'package:luckez/widgets/account/profile_details_card.dart';
import 'package:luckez/widgets/account/profile_summary_card.dart';

void main() {
  Widget host(Widget child) => MaterialApp(
        home: Scaffold(body: Center(child: SizedBox(width: 280, child: child))),
      );

  testWidgets('Guest profile retains guidance and hides photo and chevron',
      (tester) async {
    await tester.pumpWidget(host(const AccountProfileCard(
      isLoggedIn: false,
      displayName: 'Hidden name',
      email: 'hidden@example.com',
      photoUrl: 'https://example.com/avatar.png',
      onTap: null,
    )));
    expect(find.text('로그인이 필요해요'), findsOneWidget);
    expect(find.text('Hidden name'), findsNothing);
    expect(find.byType(Image), findsNothing);
    expect(find.byIcon(Icons.chevron_right), findsNothing);
    expect(tester.getSize(find.byType(ProfileAvatar)), const Size(44, 44));
    expect(tester.widget<Icon>(find.byIcon(Icons.account_circle_outlined)).size,
        28);
  });

  for (final name in [' Name ', ' ', null]) {
    testWidgets('Member profile preserves name fallback and callback: $name',
        (tester) async {
      var calls = 0;
      await tester.pumpWidget(host(AccountProfileCard(
        isLoggedIn: true,
        displayName: name,
        email: ' user@example.com ',
        photoUrl: null,
        onTap: () => calls++,
      )));
      expect(
          find.text(
              name?.trim().isNotEmpty == true ? 'Name' : 'user@example.com'),
          findsWidgets);
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);
      await tester.tap(find.byType(AccountProfileCard));
      expect(calls, 1);
    });
  }

  testWidgets('Activity menu preserves order counts separators and callbacks',
      (tester) async {
    final calls = <String>[];
    await tester.pumpWidget(host(AccountActivityMenu(items: [
      AccountActivityMenuItemData(
        icon: Icons.confirmation_number_outlined,
        title: '저장한 번호',
        trailingText: '3개',
        onTap: () => calls.add('saved'),
      ),
      AccountActivityMenuItemData(
        icon: Icons.shopping_bag_outlined,
        title: '구매한 번호',
        trailingText: '1개',
        onTap: () => calls.add('purchased'),
      ),
    ])));
    expect(find.text('3개'), findsOneWidget);
    expect(find.text('1개'), findsOneWidget);
    expect(find.byType(Divider), findsOneWidget);
    expect(tester.getTopLeft(find.text('저장한 번호')).dy,
        lessThan(tester.getTopLeft(find.text('구매한 번호')).dy));
    await tester.tap(find.text('저장한 번호'));
    await tester.tap(find.text('구매한 번호'));
    expect(calls, ['saved', 'purchased']);
  });

  testWidgets('Shared avatar trims URLs and handles image load failure',
      (tester) async {
    await tester.pumpWidget(host(const ProfileAvatar(
      photoUrl: ' https://example.com/avatar.png ',
      size: 72,
    )));
    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as NetworkImage).url, 'https://example.com/avatar.png');
    expect(image.width, 72);
    expect(image.height, 72);
    await tester.pumpWidget(host(Builder(
        builder: (context) => Center(
            child: image.errorBuilder!(context, Exception('failed'), null)))));
    expect(find.byIcon(Icons.account_circle_outlined), findsOneWidget);
    expect(tester.getSize(find.byType(Container)), const Size(72, 72));
  });

  testWidgets(
      'Profile summary retains avatar dimensions and edit enabled state',
      (tester) async {
    var edits = 0;
    await tester.pumpWidget(host(ProfileSummaryCard(
      name: 'Name',
      email: 'user@example.com',
      photoUrl: null,
      onEditName: () => edits++,
    )));
    expect(tester.getSize(find.byType(ProfileAvatar)), const Size(72, 72));
    await tester.tap(find.text('이름 수정'));
    expect(edits, 1);
    await tester.pumpWidget(host(const ProfileSummaryCard(
      name: 'Name',
      email: 'user@example.com',
      photoUrl: null,
      onEditName: null,
    )));
    expect(
        tester.widget<TextButton>(find.byType(TextButton)).onPressed, isNull);
  });

  for (final admin in [false, true]) {
    testWidgets('Profile details preserve role label (admin: $admin)',
        (tester) async {
      await tester.pumpWidget(host(ProfileDetailsCard(
        role: admin ? 'admin' : 'user',
        userId: 'long-user-id-that-must-not-overflow-the-information-row',
      )));
      expect(find.text(admin ? '관리자' : '일반 회원'), findsOneWidget);
      expect(find.text('사용자 ID'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Name dialog returns trimmed input and disposes safely on reopen',
      (tester) async {
    String? result;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) {
      return Scaffold(
          body: TextButton(
        onPressed: () async {
          result = await showDialog<String>(
            context: context,
            builder: (_) => const NameEditDialog(initialName: 'Original'),
          );
        },
        child: const Text('Open'),
      ));
    })));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Original');
    await tester.enterText(find.byType(TextField), ' Updated ');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(result, 'Updated');
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(tester.takeException(), isNull);
  });
}
