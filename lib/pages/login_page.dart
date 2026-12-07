import 'package:flutter/material.dart';
import 'package:luckez/models/auth_callbacks.dart';
import 'package:luckez/pages/password_reset_page.dart';
import 'package:luckez/services/auth_service.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/theme/app_layout.dart';
import 'package:luckez/widgets/auth_form_widgets.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    required this.onSubmit,
    required this.onGooglePressed,
    required this.onSignUpPressed,
  });

  final EmailPasswordSubmitted onSubmit;
  final GoogleAuthSubmitted onGooglePressed;
  final VoidCallback onSignUpPressed;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool isSubmitting = false;
  bool isGoogleSubmitting = false;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() => _authenticate(() => widget.onSubmit(
        emailController.text.trim(),
        passwordController.text,
      ));

  Future<void> _authenticate(Future<bool> Function() action,
      {bool google = false}) async {
    if (isSubmitting) return;
    setState(() {
      isSubmitting = true;
      isGoogleSubmitting = google;
    });
    try {
      final success = await action();
      if (mounted && success && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
          isGoogleSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text('로그인'),
      ),
      body: SafeArea(
        top: false,
        child: PageContentWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            children: [
              AuthFormCard(
                children: [
                  SocialAuthButton(
                    icon: Icons.g_mobiledata,
                    label: 'Google로 로그인하기',
                    isLoading: isGoogleSubmitting,
                    onPressed: isSubmitting
                        ? null
                        : () =>
                            _authenticate(widget.onGooglePressed, google: true),
                  ),
                  const SizedBox(height: 16),
                  const AuthDivider(label: '이메일 로그인'),
                  const SizedBox(height: 16),
                  AuthTextField(
                    controller: emailController,
                    enabled: !isSubmitting,
                    label: '이메일',
                    keyboardType: TextInputType.emailAddress,
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 10),
                  AuthPasswordField(
                    controller: passwordController,
                    enabled: !isSubmitting,
                    label: '비밀번호',
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: isSubmitting
                          ? null
                          : () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => PasswordResetPage(
                                    initialEmail: emailController.text.trim(),
                                    onSubmit: (email) => AuthService()
                                        .sendPasswordResetEmail(email),
                                  ),
                                ),
                              );
                            },
                      child: const Text('비밀번호를 잊으셨나요?'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  PrimaryAuthButton(
                    label: '로그인',
                    isLoading: isSubmitting && !isGoogleSubmitting,
                    onPressed: isSubmitting ? null : _submit,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              AuthSwitchText(
                text: '계정이 없나요?',
                actionText: '회원가입',
                onPressed: isSubmitting ? null : widget.onSignUpPressed,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
