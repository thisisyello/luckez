import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/models/session_state.dart';
import 'package:luckez/pages/account_page.dart';
import 'package:luckez/pages/login_page.dart';
import 'package:luckez/pages/profile_page.dart';
import 'package:luckez/widgets/account/name_edit_dialog.dart';
import 'package:luckez/widgets/account/profile_summary_card.dart';

ValueNotifier<SessionState> testSession({bool loggedIn = true}) {
  final session = ValueNotifier(loggedIn
      ? const SessionState(
          userId: 'user-id', displayName: 'Original', email: 'user@example.com')
      : const SessionState());
  addTearDown(session.dispose);
  return session;
}

AccountPage account({bool loggedIn = true, VoidCallback? onSaved}) {
  final session = testSession(loggedIn: loggedIn);
  return AccountPage(
    session: session,
    savedNumbersCount: 3,
    purchasedNumbersCount: 1,
    savedNumbers: const [],
    onGooglePressed: () async => false,
    onEmailLoginPressed: (_, __) async => false,
    onEmailSignUpPressed: (_, __, ___) async => false,
    onPasswordReset: (_) async {},
    onPasswordReauthenticate: (_, __) async {},
    onGoogleReauthenticate: () async {},
    onDisplayNameSubmit: (name) async {
      session.value = SessionState(
        userId: session.value.userId,
        displayName: name,
        email: session.value.email,
      );
    },
    onSavedNumbersPressed: onSaved,
  );
}

void main() {
  testWidgets('Guest account still opens the login page', (tester) async {
    await tester.pumpWidget(MaterialApp(home: account(loggedIn: false)));
    expect(find.text('로그인이 필요해요'), findsOneWidget);
    expect(find.text('나의 활동'), findsNothing);
    await tester.tap(find.text('로그인'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Account saved numbers menu still forwards the page callback',
      (tester) async {
    var calls = 0;
    await tester.pumpWidget(MaterialApp(home: account(onSaved: () => calls++)));
    expect(find.text('3개'), findsOneWidget);
    expect(find.text('1개'), findsOneWidget);
    await tester.tap(find.text('저장한 번호'));
    expect(calls, 1);
  });

  testWidgets('Name editing still saves and updates the account profile card',
      (tester) async {
    await tester.pumpWidget(MaterialApp(home: account()));
    await tester.tap(find.text('Original'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);
    await tester.tap(find.text('이름 수정'));
    await tester.pumpAndSettle();
    expect(find.byType(NameEditDialog), findsOneWidget);
    await tester.enterText(find.byType(TextField), ' Updated ');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsNothing);
    expect(find.text('Updated'), findsOneWidget);
    await tester.tap(find.text('Updated'));
    await tester.pumpAndSettle();
    expect(
        tester.widget<ProfileSummaryCard>(find.byType(ProfileSummaryCard)).name,
        'Updated');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Name save failure stays on profile and keeps its current name',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: ProfilePage(
      userId: 'user-id',
      session: testSession(),
      onPasswordReauthenticate: (_, __) async {},
      onGoogleReauthenticate: () async {},
      onDisplayNameSubmit: (_) async => throw Exception('failed'),
    )));
    await tester.tap(find.text('이름 수정'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Updated');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.text('Original'), findsOneWidget);
    expect(find.text('이름 수정에 실패했어요'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 1024.0]) {
    testWidgets('Account and profile layouts fit width $width', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(home: account()));
      expect(find.text('나의 번호'), findsOneWidget);
      expect(find.text('나의 활동'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Original'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileSummaryCard), findsOneWidget);
      expect(find.text('일반 회원'), findsOneWidget);
      expect(tester.getSize(find.byType(ProfileSummaryCard)).width,
          lessThanOrEqualTo(480));
      expect(tester.takeException(), isNull);
    });
  }
}
