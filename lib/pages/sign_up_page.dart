import 'package:flutter/material.dart';
import 'package:luckez/models/auth_callbacks.dart';
import 'package:luckez/services/auth_input_validator.dart';
import 'package:luckez/services/auth_error_messages.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/theme/app_layout.dart';
import 'package:luckez/widgets/auth_form_widgets.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({
    super.key,
    required this.onGooglePressed,
    required this.onEmailSubmit,
    required this.onLoginPressed,
  });

  final GoogleAuthSubmitted onGooglePressed;
  final EmailSignUpSubmitted onEmailSubmit;
  final VoidCallback onLoginPressed;

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  static const _validator = AuthInputValidator();
  static const _messages = AuthErrorMessages();
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final passwordConfirmController = TextEditingController();
  String? errorText;
  bool hasSubmitted = false;
  bool isSubmitting = false;
  bool isGoogleSubmitting = false;

  String? get passwordConfirmError {
    final confirmation = passwordConfirmController.text;
    if (confirmation.isEmpty && !hasSubmitted) return null;
    final error = _validator.validatePasswordConfirmation(
      passwordController.text,
      confirmation,
    );
    return error == null ? null : _messages.input(error);
  }

  void _onPasswordChanged(String _) {
    setState(() {});
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    passwordConfirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (isSubmitting) return;
    final displayName = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    final passwordConfirm = passwordConfirmController.text;

    setState(() {
      hasSubmitted = true;
      errorText = null;
    });

    final nameError = _validator.validateDisplayName(displayName);
    if (nameError != null) {
      setState(() {
        errorText = _messages.input(nameError);
      });
      return;
    }

    if (_validator.validatePasswordConfirmation(password, passwordConfirm) !=
        null) {
      return;
    }

    setState(() {
      errorText = null;
    });
    await _authenticate(
        () => widget.onEmailSubmit(displayName, email, password));
  }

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
        title: const Text('회원가입'),
      ),
      body: SafeArea(
        top: false,
        child: PageContentWidth(
          child: FocusTraversalGroup(
            policy: WidgetOrderTraversalPolicy(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
              children: [
                AuthFormCard(
                  children: [
                    SocialAuthButton(
                      icon: Icons.g_mobiledata,
                      label: 'Google로 가입하기',
                      isLoading: isGoogleSubmitting,
                      onPressed: isSubmitting
                          ? null
                          : () => _authenticate(widget.onGooglePressed,
                              google: true),
                    ),
                    const SizedBox(height: 16),
                    const AuthDivider(label: '이메일 가입'),
                    const SizedBox(height: 16),
                    AuthTextField(
                      controller: nameController,
                      enabled: !isSubmitting,
                      label: '이름',
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 10),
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
                      onChanged: _onPasswordChanged,
                      onSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 10),
                    AuthPasswordField(
                      controller: passwordConfirmController,
                      enabled: !isSubmitting,
                      label: '비밀번호 확인',
                      onChanged: _onPasswordChanged,
                      errorText: passwordConfirmError,
                      onSubmitted: (_) => _submit(),
                    ),
                    if (errorText != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        errorText!,
                        style: const TextStyle(
                          color: redColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    PrimaryAuthButton(
                      label: '이메일로 가입하기',
                      isLoading: isSubmitting && !isGoogleSubmitting,
                      onPressed: isSubmitting ? null : _submit,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                AuthSwitchText(
                  text: '이미 계정이 있나요?',
                  actionText: '로그인',
                  onPressed: isSubmitting ? null : widget.onLoginPressed,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
