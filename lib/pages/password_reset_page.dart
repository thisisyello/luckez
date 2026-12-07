import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:luckez/services/auth_input_validator.dart';
import 'package:luckez/services/auth_error_messages.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/theme/app_layout.dart';
import 'package:luckez/widgets/app_button.dart';
import 'package:luckez/widgets/auth_form_widgets.dart';

class PasswordResetPage extends StatefulWidget {
  const PasswordResetPage({
    super.key,
    this.initialEmail = '',
    required this.onSubmit,
  });

  final String initialEmail;
  final Future<void> Function(String email) onSubmit;

  @override
  State<PasswordResetPage> createState() => _PasswordResetPageState();
}

class _PasswordResetPageState extends State<PasswordResetPage> {
  static const _validator = AuthInputValidator();
  static const _messages = AuthErrorMessages();
  late final TextEditingController emailController;
  String? emailError;
  String? requestError;
  bool isSubmitting = false;
  bool isSent = false;

  @override
  void initState() {
    super.initState();
    emailController = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (isSubmitting || isSent) return;

    final email = emailController.text.trim();
    final error = _validator.validatePasswordResetEmail(email);
    setState(() {
      emailError = error == null ? null : _messages.input(error);
      requestError = null;
    });
    if (error != null) return;

    setState(() => isSubmitting = true);
    try {
      await widget.onSubmit(email);
      if (mounted) setState(() => isSent = true);
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      final feedback = _messages.passwordReset(error.code);
      setState(() {
        isSent = feedback.isSent;
        emailError = feedback.emailError;
        requestError = feedback.requestError;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          requestError = _messages.passwordReset(null).requestError;
        });
      }
    } finally {
      if (mounted) setState(() => isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(title: const Text('비밀번호 재설정')),
      body: SafeArea(
        top: false,
        child: PageContentWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            children: [
              AuthFormCard(
                children: [
                  AuthTextField(
                    controller: emailController,
                    label: '이메일',
                    keyboardType: TextInputType.emailAddress,
                    errorText: emailError,
                    enabled: !isSubmitting && !isSent,
                    onChanged: (_) => setState(() {
                      emailError = null;
                      requestError = null;
                    }),
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 14),
                  if (isSent) ...[
                    const Text(
                      '비밀번호 재설정 메일을 보냈어요. 이메일을 확인해주세요.',
                      style: TextStyle(color: textPrimaryColor, height: 1.5),
                    ),
                    const SizedBox(height: 14),
                    AppButton.primary(
                      label: '로그인으로 돌아가기',
                      height: 54,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ] else ...[
                    if (requestError != null) ...[
                      Text(requestError!,
                          style: const TextStyle(color: redColor)),
                      const SizedBox(height: 14),
                    ],
                    AppButton.primary(
                      label: '재설정 메일 보내기',
                      height: 54,
                      isLoading: isSubmitting,
                      onPressed: _submit,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 18),
              const Text(
                'Google로 가입한 경우 Google 로그인을 이용해주세요.',
                textAlign: TextAlign.center,
                style: TextStyle(color: greyColor, fontSize: 13, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
