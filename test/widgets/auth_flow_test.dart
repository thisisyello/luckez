import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/navigation/auth_flow.dart';
import 'package:luckez/pages/login_page.dart';
import 'package:luckez/pages/password_reset_page.dart';
import 'package:luckez/pages/sign_up_page.dart';
import 'package:luckez/widgets/auth_form_widgets.dart';

Future<void> openFlow(
  WidgetTester tester,
  AuthFlow flow,
  AuthScreen initialScreen,
) async {
  await tester.pumpWidget(MaterialApp(
    home: Builder(
        builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () =>
                    Navigator.of(context).push<void>(MaterialPageRoute(
                  builder: (context) => Scaffold(
                    appBar: AppBar(title: const Text('Origin')),
                    body: TextButton(
                      onPressed: () =>
                          flow.open(context, initialScreen: initialScreen),
                      child: const Text('Open auth'),
                    ),
                  ),
                )),
                child: const Text('Root'),
              ),
            )),
  ));
  await tester.tap(find.text('Root'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Open auth'));
  await tester.pumpAndSettle();
}

Future<void> switchScreen(WidgetTester tester) async {
  final button = find.descendant(
    of: find.byType(AuthSwitchText),
    matching: find.byType(TextButton),
  );
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  final unsuccessfulFlow = AuthFlow(
    onPasswordReset: (_) async {},
    onGoogleSubmit: () async => false,
    onEmailLogin: (_, __) async => false,
    onEmailSignUp: (_, __, ___) async => false,
  );

  for (final initialScreen in AuthScreen.values) {
    testWidgets(
        'Repeated switches return directly to origin from $initialScreen',
        (tester) async {
      await openFlow(tester, unsuccessfulFlow, initialScreen);
      for (var index = 0; index < 8; index++) {
        await switchScreen(tester);
        expect(find.byType(AuthSwitchText), findsOneWidget);
      }
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Origin'), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
      expect(find.byType(SignUpPage), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Root'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Google pending, cancellation and success survive $initialScreen',
        (tester) async {
      final pending = Completer<bool>();
      var calls = 0;
      final flow = AuthFlow(
        onPasswordReset: (_) async {},
        onGoogleSubmit: () {
          calls++;
          return calls == 1 ? pending.future : Future.value(true);
        },
        onEmailLogin: (_, __) async => false,
        onEmailSignUp: (_, __, ___) async => false,
      );
      await openFlow(tester, flow, initialScreen);
      await switchScreen(tester);
      await tester.tap(find.byType(SocialAuthButton));
      await tester.pump();
      expect(calls, 1);
      expect(
          tester.widget<AuthSwitchText>(find.byType(AuthSwitchText)).onPressed,
          isNull);
      pending.complete(false);
      await tester.pumpAndSettle();
      expect(find.byType(AuthSwitchText), findsOneWidget);
      expect(
          tester.widget<AuthSwitchText>(find.byType(AuthSwitchText)).onPressed,
          isNotNull);
      await tester.tap(find.byType(SocialAuthButton));
      await tester.pumpAndSettle();
      expect(calls, 2);
      expect(find.text('Root'), findsOneWidget);
      expect(find.text('Origin'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Switched login forwards email and raw password to its callback',
      (tester) async {
    (String, String)? submitted;
    final flow = AuthFlow(
      onPasswordReset: (_) async {},
      onGoogleSubmit: () async => false,
      onEmailLogin: (email, password) async {
        submitted = (email, password);
        return false;
      },
      onEmailSignUp: (_, __, ___) async => false,
    );
    await openFlow(tester, flow, AuthScreen.signUp);
    await switchScreen(tester);
    await tester.enterText(find.byType(TextField).at(0), ' user@example.com ');
    await tester.enterText(find.byType(TextField).at(1), ' secret ');
    await tester.ensureVisible(find.byType(PrimaryAuthButton));
    await tester.tap(find.byType(PrimaryAuthButton));
    await tester.pumpAndSettle();
    expect(submitted, ('user@example.com', ' secret '));
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('Switched signup forwards its fields and closes on success',
      (tester) async {
    (String, String, String)? submitted;
    final flow = AuthFlow(
      onPasswordReset: (_) async {},
      onGoogleSubmit: () async => false,
      onEmailLogin: (_, __) async => false,
      onEmailSignUp: (name, email, password) async {
        submitted = (name, email, password);
        return true;
      },
    );
    await openFlow(tester, flow, AuthScreen.login);
    await switchScreen(tester);
    final values = [' Name ', ' user@example.com ', ' secret ', ' secret '];
    for (var index = 0; index < values.length; index++) {
      await tester.enterText(find.byType(TextField).at(index), values[index]);
    }
    await tester.pump();
    await tester.ensureVisible(find.byType(PrimaryAuthButton));
    await tester.tap(find.byType(PrimaryAuthButton));
    await tester.pumpAndSettle();
    expect(submitted, ('Name', 'user@example.com', ' secret '));
    expect(find.text('Root'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Password reset returns to the same switched login with its email',
      (tester) async {
    String? resetEmail;
    final flow = AuthFlow(
      onGoogleSubmit: () async => false,
      onEmailLogin: (_, __) async => false,
      onEmailSignUp: (_, __, ___) async => false,
      onPasswordReset: (email) async {
        resetEmail = email;
      },
    );
    await openFlow(tester, flow, AuthScreen.signUp);
    await switchScreen(tester);
    await tester.enterText(find.byType(TextField).first, 'user@example.com');
    await tester.tap(find.text('비밀번호를 잊으셨나요?'));
    await tester.pumpAndSettle();
    expect(find.byType(PasswordResetPage), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'user@example.com');
    await tester.tap(find.text('재설정 메일 보내기'));
    await tester.pumpAndSettle();
    expect(resetEmail, 'user@example.com');
    expect(find.text('비밀번호 재설정 메일을 보냈어요. 이메일을 확인해주세요.'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        'user@example.com');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Origin'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Stale switch callbacks do not navigate after route replacement',
      (tester) async {
    await openFlow(tester, unsuccessfulFlow, AuthScreen.login);
    final staleCallback =
        tester.widget<AuthSwitchText>(find.byType(AuthSwitchText)).onPressed!;
    staleCallback();
    staleCallback();
    await tester.pumpAndSettle();
    expect(find.byType(SignUpPage), findsOneWidget);
    staleCallback();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Origin'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
