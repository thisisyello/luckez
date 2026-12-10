import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/models/session_state.dart';
import 'package:luckez/pages/account_deletion_page.dart';
import 'package:luckez/pages/account_page.dart';
import 'package:luckez/pages/profile_page.dart';
import 'package:luckez/widgets/account/profile_summary_card.dart';

void main() {
  late ValueNotifier<SessionState> session;
  setUp(() {
    session = ValueNotifier(const SessionState(
      userId: 'a',
      displayName: 'Before',
      email: 'user@example.com',
    ));
  });
  tearDown(() => session.dispose());

  ProfilePage profile({Future<void> Function(String)? save}) => ProfilePage(
        session: session,
        userId: 'a',
        onDisplayNameSubmit: save ?? (_) async {},
        onPasswordReauthenticate: (_, __) async {},
        onGoogleReauthenticate: () async {},
      );

  testWidgets(
      'Open profile reflects session name, email, photo and role changes',
      (tester) async {
    await tester.pumpWidget(MaterialApp(home: profile()));
    session.value = const SessionState(
      userId: 'a',
      displayName: 'Live name',
      email: 'updated@example.com',
      photoUrl: 'https://example.com/photo.png',
      role: 'admin',
    );
    await tester.pump();
    final card =
        tester.widget<ProfileSummaryCard>(find.byType(ProfileSummaryCard));
    expect(card.name, 'Live name');
    expect(card.email, 'updated@example.com');
    expect(card.photoUrl, 'https://example.com/photo.png');
    expect(find.text('관리자'), findsOneWidget);
    session.value = const SessionState(userId: 'a', displayName: 'No photo');
    await tester.pump();
    expect(find.byType(Image), findsNothing);
    expect(find.text('일반 회원'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Account card uses session updates without a navigation result',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: AccountPage(
      session: session,
      savedNumbersCount: 0,
      purchasedNumbersCount: 0,
      savedNumbers: const [],
      onGooglePressed: () async => false,
      onEmailLoginPressed: (_, __) async => false,
      onEmailSignUpPressed: (_, __, ___) async => false,
      onPasswordReset: (_) async {},
      onPasswordReauthenticate: (_, __) async {},
      onGoogleReauthenticate: () async {},
    )));
    session.value = const SessionState(userId: 'a', displayName: 'Changed');
    await tester.pump();
    expect(find.text('Changed'), findsOneWidget);
    expect(find.text('Before'), findsNothing);
    session.value = const SessionState();
    await tester.pump();
    expect(find.text('로그인이 필요해요'), findsOneWidget);
    expect(find.text('나의 활동'), findsNothing);
  });

  for (final loggedOut in [false, true]) {
    testWidgets(
        'Profile stops exposing old account after session changes: $loggedOut',
        (tester) async {
      await tester.pumpWidget(MaterialApp(home: profile()));
      session.value = loggedOut
          ? const SessionState()
          : const SessionState(userId: 'b', displayName: 'Other account');
      await tester.pump();
      expect(find.byType(ProfileSummaryCard), findsNothing);
      expect(find.text('Before'), findsNothing);
      expect(find.text('이름 수정'), findsNothing);
      expect(
          find.text(loggedOut ? '로그인이 필요해요' : '다른 계정으로 변경됐어요'), findsOneWidget);
    });
  }

  testWidgets('Session change while editing prevents submitting the old name',
      (tester) async {
    var calls = 0;
    await tester
        .pumpWidget(MaterialApp(home: profile(save: (_) async => calls++)));
    await tester.tap(find.text('이름 수정'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Old account edit');
    session.value =
        const SessionState(userId: 'b', displayName: 'Other account');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(find.text('다른 계정으로 변경됐어요'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Late name save does not close an account-switch notice',
      (tester) async {
    final pending = Completer<void>();
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigator,
      home: const Scaffold(body: Text('Root')),
    ));
    navigator.currentState!.push(MaterialPageRoute<void>(
      builder: (_) => profile(save: (_) => pending.future),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('이름 수정'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Updated');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    session.value = const SessionState(userId: 'b');
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.text('다른 계정으로 변경됐어요'), findsOneWidget);
    expect(navigator.currentState!.canPop(), isTrue);
    expect(tester.takeException(), isNull);
  });

  for (final google in [false, true]) {
    testWidgets('Deletion reauthentication uses injected callbacks: $google',
        (tester) async {
      session.value =
          SessionState(userId: 'a', useGoogleReauthentication: google);
      var googleCalls = 0;
      (String, String)? passwordArgs;
      await tester.pumpWidget(MaterialApp(
          home: ProfilePage(
        userId: 'a',
        session: session,
        onDisplayNameSubmit: (_) async {},
        onPasswordReauthenticate: (email, password) async {
          passwordArgs = (email, password);
        },
        onGoogleReauthenticate: () async {
          googleCalls++;
        },
      )));
      await tester.tap(find.text('회원 탈퇴'));
      await tester.pumpAndSettle();
      final deletion =
          tester.widget<AccountDeletionPage>(find.byType(AccountDeletionPage));
      if (google) {
        await deletion.onGoogleVerify!();
        expect(googleCalls, 1);
      } else {
        expect(deletion.onGoogleVerify, isNull);
        await deletion.onVerify('user@example.com', ' secret ');
        expect(passwordArgs, ('user@example.com', ' secret '));
      }
      session.value = const SessionState(userId: 'b');
      final verify = google
          ? deletion.onGoogleVerify!()
          : deletion.onVerify('other@example.com', 'password');
      await expectLater(verify, throwsStateError);
      expect(googleCalls, google ? 1 : 0);
      expect(tester.takeException(), isNull);
    });
  }
}
