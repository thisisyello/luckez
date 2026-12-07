import 'package:flutter/material.dart';
import 'package:luckez/pages/account_deletion_page.dart';
import 'package:luckez/services/auth_service.dart';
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
    required this.displayName,
    required this.email,
    required this.photoUrl,
    required this.role,
    required this.onDisplayNameSubmit,
  });

  final String userId;
  final String? displayName;
  final String? email;
  final String? photoUrl;
  final String role;
  final DisplayNameSubmitted onDisplayNameSubmit;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const _validator = AuthInputValidator();
  late String? displayName;
  bool isSubmitting = false;

  @override
  void initState() {
    super.initState();
    displayName = widget.displayName;
  }

  @override
  Widget build(BuildContext context) {
    final name =
        _displayText(displayName) ?? _displayText(widget.email) ?? '익명';
    final emailText = _displayText(widget.email) ?? '이메일 정보 없음';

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
                photoUrl: widget.photoUrl,
                onEditName:
                    isSubmitting ? null : () => _openNameEditDialog(name),
              ),
              const SizedBox(height: 14),
              ProfileDetailsCard(
                role: widget.role,
                userId: widget.userId,
              ),
              const SizedBox(height: 18),
              Center(
                child: TextButton.icon(
                  onPressed: () {
                    final authService = AuthService();
                    final providers = authService.currentUser?.providerData;
                    final useGoogle = providers != null &&
                        providers
                            .any((item) => item.providerId == 'google.com') &&
                        !providers.any((item) => item.providerId == 'password');
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => AccountDeletionPage(
                          onGoogleVerify: useGoogle
                              ? authService.reauthenticateWithGoogle
                              : null,
                          onVerify: (email, password) => authService
                              .reauthenticateWithPassword(email, password),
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
  }

  Future<void> _openNameEditDialog(String currentName) async {
    final updatedName = await showDialog<String>(
      context: context,
      builder: (_) => NameEditDialog(initialName: currentName),
    );

    final trimmedName = updatedName?.trim();

    if (trimmedName == null ||
        _validator.validateDisplayName(trimmedName) != null ||
        trimmedName == displayName) {
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      await widget.onDisplayNameSubmit(trimmedName);

      if (!mounted) {
        return;
      }

      setState(() {
        displayName = trimmedName;
      });

      Navigator.of(context).pop(trimmedName);
    } catch (_) {
      if (!mounted) {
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
}
