import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luckez/pages/login_page.dart';
import 'package:luckez/pages/sign_up_page.dart';
import 'package:luckez/widgets/auth_form_widgets.dart';

void main() {
  for (final signup in [false, true]) {
    final title = signup ? 'Signup' : 'Login';

    Widget page({
      required Future<bool> Function() email,
      required Future<bool> Function() google,
    }) =>
        signup
            ? SignUpPage(
                onEmailSubmit: (_, __, ___) => email(),
                onGooglePressed: google,
                onLoginPressed: () {},
              )
            : LoginPage(
                onPasswordReset: (_) async {},
                onSubmit: (_, __) => email(),
                onGooglePressed: google,
                onSignUpPressed: () {},
              );

    Future<void> fillForm(WidgetTester tester) async {
      final values = signup
          ? ['Name', 'user@example.com', ' secret ', ' secret ']
          : ['user@example.com', ' secret '];
      for (var index = 0; index < values.length; index++) {
        await tester.enterText(find.byType(TextField).at(index), values[index]);
      }
      await tester.pump();
    }

    for (final google in [false, true]) {
      testWidgets(
          '$title blocks duplicate requests and restores after failure '
          '(google: $google)', (tester) async {
        final pending = Completer<bool>();
        var emailCalls = 0;
        var googleCalls = 0;
        await tester.pumpWidget(MaterialApp(
          home: page(
            email: () {
              emailCalls++;
              return pending.future;
            },
            google: () {
              googleCalls++;
              return pending.future;
            },
          ),
        ));
        await fillForm(tester);
        final submit = google
            ? find.byType(SocialAuthButton)
            : find.byType(PrimaryAuthButton);
        await tester.ensureVisible(submit);
        await tester.tap(submit);
        await tester.pump();

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(
            tester
                .widget<PrimaryAuthButton>(find.byType(PrimaryAuthButton))
                .onPressed,
            isNull);
        expect(
            tester
                .widget<SocialAuthButton>(find.byType(SocialAuthButton))
                .onPressed,
            isNull);
        expect(
            tester
                .widget<AuthSwitchText>(find.byType(AuthSwitchText))
                .onPressed,
            isNull);
        for (final field
            in tester.widgetList<TextField>(find.byType(TextField))) {
          expect(field.enabled, isFalse);
          field.onSubmitted?.call('');
        }
        await tester.pump();
        expect(emailCalls, google ? 0 : 1);
        expect(googleCalls, google ? 1 : 0);

        pending.complete(false);
        await tester.pumpAndSettle();
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(
            tester
                .widget<PrimaryAuthButton>(find.byType(PrimaryAuthButton))
                .onPressed,
            isNotNull);
        expect(
            tester
                .widget<SocialAuthButton>(find.byType(SocialAuthButton))
                .onPressed,
            isNotNull);
        final fields = tester.widgetList<TextField>(find.byType(TextField));
        expect(fields.every((field) => field.enabled == true), isTrue);
        expect(fields.map((field) => field.controller!.text),
            contains(' secret '));

        await tester.ensureVisible(submit);
        await tester.tap(submit);
        await tester.pumpAndSettle();
        expect(emailCalls, google ? 0 : 2);
        expect(googleCalls, google ? 2 : 0);
      });
    }

    testWidgets('$title closes the authentication flow only on success',
        (tester) async {
      final navigator = GlobalKey<NavigatorState>();
      final pending = Completer<bool>();
      await tester.pumpWidget(MaterialApp(
        navigatorKey: navigator,
        home: const Scaffold(body: Text('Root')),
      ));
      navigator.currentState!.push(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Account')),
      ));
      await tester.pumpAndSettle();
      navigator.currentState!.push(MaterialPageRoute<void>(
        builder: (_) => page(
          email: () => pending.future,
          google: () async => false,
        ),
      ));
      await tester.pumpAndSettle();
      await fillForm(tester);
      await tester.ensureVisible(find.byType(PrimaryAuthButton));
      await tester.tap(find.byType(PrimaryAuthButton));
      await tester.pump();
      pending.complete(true);
      await tester.pumpAndSettle();
      expect(find.text('Root'), findsOneWidget);
      expect(navigator.currentState!.canPop(), isFalse);
      expect(tester.takeException(), isNull);
    });

    for (final completedTransition in [false, true]) {
      testWidgets(
          '$title ignores late success after leaving '
          '(transition completed: $completedTransition)', (tester) async {
        final navigator = GlobalKey<NavigatorState>();
        final pending = Completer<bool>();
        await tester.pumpWidget(MaterialApp(
          navigatorKey: navigator,
          home: const Scaffold(body: Text('Root')),
        ));
        navigator.currentState!.push(MaterialPageRoute<void>(
          builder: (_) => page(
            email: () async => false,
            google: () => pending.future,
          ),
        ));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(SocialAuthButton));
        await tester.pump();
        navigator.currentState!.pop();
        if (completedTransition) await tester.pumpAndSettle();
        navigator.currentState!.push(MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Other page')),
        ));
        pending.complete(true);
        await tester.pumpAndSettle();
        expect(find.text('Other page'), findsOneWidget);
        expect(navigator.currentState!.canPop(), isTrue);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
