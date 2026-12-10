import 'package:flutter/material.dart';
import 'package:luckez/models/auth_callbacks.dart';
import 'package:luckez/pages/login_page.dart';
import 'package:luckez/pages/sign_up_page.dart';

enum AuthScreen { login, signUp }

class AuthFlow {
  const AuthFlow({
    required this.onGoogleSubmit,
    required this.onEmailLogin,
    required this.onEmailSignUp,
    required this.onPasswordReset,
  });

  final GoogleAuthSubmitted onGoogleSubmit;
  final EmailPasswordSubmitted onEmailLogin;
  final EmailSignUpSubmitted onEmailSignUp;
  final PasswordResetSubmitted onPasswordReset;

  Future<void> open(BuildContext context,
          {required AuthScreen initialScreen}) =>
      Navigator.of(context).push<void>(_route(initialScreen));

  MaterialPageRoute<void> _route(AuthScreen screen) => MaterialPageRoute<void>(
        builder: (context) => switch (screen) {
          AuthScreen.login => LoginPage(
              onSubmit: onEmailLogin,
              onGooglePressed: onGoogleSubmit,
              onPasswordReset: onPasswordReset,
              onSignUpPressed: () => _replace(context, AuthScreen.signUp),
            ),
          AuthScreen.signUp => SignUpPage(
              onGooglePressed: onGoogleSubmit,
              onEmailSubmit: onEmailSignUp,
              onLoginPressed: () => _replace(context, AuthScreen.login),
            ),
        },
      );

  void _replace(BuildContext context, AuthScreen screen) {
    if (!context.mounted || ModalRoute.of(context)?.isCurrent != true) return;
    // 인증 화면끼리는 교체해 반복 전환해도 뒤로가기 경로가 늘어나지 않게 합니다.
    Navigator.of(context).pushReplacement<void, void>(_route(screen));
  }
}
