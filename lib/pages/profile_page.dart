import 'package:flutter/material.dart';
import 'package:luckez/pages/account_deletion_page.dart';
import 'package:flutter/foundation.dart';
import 'package:luckez/models/session_state.dart';
import 'package:luckez/models/auth_callbacks.dart';
import 'package:luckez/services/auth_input_validator.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/theme/app_layout.dart';
import 'package:luckez/widgets/account/name_edit_dialog.dart';
import 'package:luckez/widgets/account/profile_summary_card.dart';
import 'package:luckez/widgets/account/profile_details_card.dart';

typedef DisplayNameSubmitted = Future<void> Function(String displayName);

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.userId,
    required this.session,
    required this.onPasswordReauthenticate,
    required this.onGoogleReauthenticate,
    required this.onDisplayNameSubmit,
  });

  final String userId;
  final ValueListenable<SessionState> session;
  final PasswordReauthenticationSubmitted onPasswordReauthenticate;
  final GoogleReauthenticationSubmitted onGoogleReauthenticate;
  final DisplayNameSubmitted onDisplayNameSubmit;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const _validator = AuthInputValidator();
  bool isSubmitting = false;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<SessionState>(
      valueListenable: widget.session,
      builder: (context, state, _) {
        if (state.userId != widget.userId) {
          return Scaffold(
            appBar: AppBar(title: const Text('내 정보')),
            body: Center(
                child: Text(state.isLoggedIn ? '다른 계정으로 변경됐어요' : '로그인이 필요해요')),
          );
        }
        final name = _displayText(state.displayName) ??
            _displayText(state.email) ??
            '익명';
        final emailText = _displayText(state.email) ?? '이메일 정보 없음';

        return Scaffold(
          backgroundColor: const Color(0xffF7F7F8),
          appBar: AppBar(
            title: const Text(
              '내 정보',
              style: TextStyle(
                color: blackColor,
                fontWeight: FontWeight.w800,
              ),
            ),
            centerTitle: true,
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: const IconThemeData(color: blackColor),
          ),
          body: SafeArea(
            top: false,
            child: PageContentWidth(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                children: [
                  ProfileSummaryCard(
                    name: name,
                    email: emailText,
                    photoUrl: state.photoUrl,
                    onEditName:
                        isSubmitting ? null : () => _openNameEditDialog(name),
                  ),
                  const SizedBox(height: 14),
                  ProfileDetailsCard(
                    role: state.role,
                    userId: widget.userId,
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => AccountDeletionPage(
                              onGoogleVerify: state.useGoogleReauthentication
                                  ? () => _verifyForCurrentUser(
                                      widget.onGoogleReauthenticate)
                                  : null,
                              onVerify: (email, password) =>
                                  _verifyForCurrentUser(
                                () => widget.onPasswordReauthenticate(
                                    email, password),
                              ),
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.person_remove_outlined, size: 17),
                      label: const Text('회원 탈퇴'),
                      style: TextButton.styleFrom(
                        foregroundColor: greyColor,
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openNameEditDialog(String currentName) async {
    if (isSubmitting || widget.session.value.userId != widget.userId) return;
    final updatedName = await showDialog<String>(
      context: context,
      builder: (_) => NameEditDialog(initialName: currentName),
    );

    if (!mounted || widget.session.value.userId != widget.userId) return;
    final trimmedName = updatedName?.trim();

    if (trimmedName == null ||
        _validator.validateDisplayName(trimmedName) != null ||
        trimmedName == widget.session.value.displayName) {
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      await widget.onDisplayNameSubmit(trimmedName);

      if (!mounted || widget.session.value.userId != widget.userId) return;
      if (ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (!mounted || widget.session.value.userId != widget.userId) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('이름 수정에 실패했어요'),
          duration: Duration(seconds: 1),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });
      }
    }
  }

  String? _displayText(String? value) {
    final trimmed = value?.trim();

    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }

    return trimmed;
  }

  Future<void> _verifyForCurrentUser(Future<void> Function() action) async {
    if (!mounted) throw StateError('Profile page is disposed.');
    final session = widget.session;
    final userId = widget.userId;
    if (session.value.userId != userId) {
      throw StateError('Session changed before verification.');
    }
    await action();
    if (!mounted || session.value.userId != userId) {
      throw StateError('Session changed during verification.');
    }
  }
}
