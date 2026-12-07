import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/pages/account_deletion_page.dart';
import 'package:luckez/pages/password_reset_page.dart';
import 'package:luckez/pages/sign_up_page.dart';

void main() {
  testWidgets(
      'Signup retains live password mismatch behavior and raw passwords',
      (tester) async {
    (String, String, String)? submitted;
    await tester.pumpWidget(MaterialApp(
        home: SignUpPage(
      onGooglePressed: () async => false,
      onLoginPressed: () {},
      onEmailSubmit: (name, email, password) async {
        submitted = (name, email, password);
        return false;
      },
    )));
    await tester.enterText(find.byType(TextField).at(0), ' Name ');
    await tester.enterText(find.byType(TextField).at(1), ' user@example.com ');
    await tester.enterText(find.byType(TextField).at(2), ' secret ');
    await tester.pump();
    expect(find.text('비밀번호가 일치하지 않습니다'), findsNothing);
    await tester.enterText(find.byType(TextField).at(3), 'secret');
    await tester.pump();
    expect(find.text('비밀번호가 일치하지 않습니다'), findsOneWidget);
    await tester.ensureVisible(find.text('이메일로 가입하기'));
    await tester.tap(find.text('이메일로 가입하기'));
    await tester.pump();
    expect(submitted, isNull);
    await tester.enterText(find.byType(TextField).at(3), ' secret ');
    await tester.pump();
    expect(find.text('비밀번호가 일치하지 않습니다'), findsNothing);
    await tester.ensureVisible(find.text('이메일로 가입하기'));
    await tester.tap(find.text('이메일로 가입하기'));
    expect(submitted, ('Name', 'user@example.com', ' secret '));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(2), 'changed');
    await tester.pump();
    expect(find.text('비밀번호가 일치하지 않습니다'), findsOneWidget);
  });

  testWidgets('Signup still blocks a whitespace-only name', (tester) async {
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
        home: SignUpPage(
      onGooglePressed: () async => false,
      onLoginPressed: () {},
      onEmailSubmit: (_, __, ___) async {
        calls++;
        return false;
      },
    )));
    await tester.enterText(find.byType(TextField).first, '  ');
    await tester.ensureVisible(find.text('이메일로 가입하기'));
    await tester.tap(find.text('이메일로 가입하기'));
    await tester.pump();
    expect(find.text('이름을 입력해주세요'), findsOneWidget);
    expect(calls, 0);
  });

  for (final code in [
    'user-not-found',
    'invalid-email',
    'too-many-requests',
    'network-request-failed'
  ]) {
    testWidgets('Reset page retains context-specific behavior for $code',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: PasswordResetPage(
        initialEmail: 'user@example.com',
        onSubmit: (_) async => throw FirebaseAuthException(code: code),
      )));
      await tester.tap(find.text('재설정 메일 보내기'));
      await tester.pumpAndSettle();
      if (code == 'user-not-found') {
        expect(find.text('비밀번호 재설정 메일을 보냈어요. 이메일을 확인해주세요.'), findsOneWidget);
        expect(find.text('로그인으로 돌아가기'), findsOneWidget);
      } else {
        expect(
            find.text(switch (code) {
              'invalid-email' => '올바른 이메일 주소를 입력해주세요',
              'too-many-requests' => '요청이 많아요. 잠시 후 다시 시도해주세요',
              _ => '인터넷 연결을 확인한 뒤 다시 시도해주세요',
            }),
            findsOneWidget);
        expect(
            tester.widget<TextField>(find.byType(TextField)).controller!.text,
            'user@example.com');
      }
    });
  }

  testWidgets('Password verification still requires both fields independently',
      (tester) async {
    var calls = 0;
    await tester.pumpWidget(MaterialApp(home: AccountDeletionPage(
      onVerify: (_, __) async {
        calls++;
      },
    )));
    await tester.ensureVisible(find.text('탈퇴'));
    await tester.tap(find.text('탈퇴'));
    await tester.pump();
    expect(find.text('이메일을 입력해주세요'), findsOneWidget);
    expect(find.text('비밀번호를 입력해주세요'), findsOneWidget);
    expect(calls, 0);
  });

  testWidgets(
      'Password verification does not trim password or add reset-only format rules',
      (tester) async {
    (String, String)? submitted;
    await tester.pumpWidget(MaterialApp(home: AccountDeletionPage(
      onVerify: (email, password) async {
        submitted = (email, password);
        throw FirebaseAuthException(code: 'user-mismatch');
      },
    )));
    await tester.enterText(find.byType(TextField).at(0), ' invalid ');
    await tester.enterText(find.byType(TextField).at(1), ' secret ');
    await tester.ensureVisible(find.text('탈퇴'));
    await tester.tap(find.text('탈퇴'));
    await tester.pumpAndSettle();
    expect(submitted, ('invalid', ' secret '));
    expect(find.text('현재 로그인한 계정의 이메일을 입력해주세요'), findsOneWidget);
    expect(find.text('올바른 이메일 주소를 입력해주세요'), findsNothing);
  });
}
