import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:luckez/models/session_state.dart';
import 'package:luckez/models/auth_callbacks.dart';
import 'package:luckez/models/lotto_winning_round.dart';
import 'package:luckez/models/saved_lotto_number.dart';
import 'package:luckez/navigation/auth_flow.dart';
import 'package:luckez/pages/liked_posts_page.dart';
import 'package:luckez/pages/my_comments_page.dart';
import 'package:luckez/pages/my_posts_page.dart';
import 'package:luckez/pages/profile_page.dart';
import 'package:luckez/pages/purchased_numbers_page.dart';
import 'package:luckez/pages/winning_round_admin_page.dart';
import 'package:luckez/repositories/community_repository.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/theme/app_layout.dart';
import 'package:luckez/widgets/app_button.dart';
import 'package:luckez/widgets/account/account_profile_card.dart';
import 'package:luckez/widgets/account/account_activity_menu.dart';

typedef WinningRoundSubmitted = Future<void> Function(
  LottoWinningRound winningRound,
);
typedef WinningRoundRegisteredCheck = bool Function(int round);
typedef DisplayNameSubmitted = Future<void> Function(String displayName);

class AccountPage extends StatelessWidget {
  const AccountPage({
    super.key,
    required this.session,
    required this.savedNumbersCount,
    required this.purchasedNumbersCount,
    required this.savedNumbers,
    required this.onGooglePressed,
    required this.onEmailLoginPressed,
    required this.onEmailSignUpPressed,
    required this.onPasswordReset,
    required this.onPasswordReauthenticate,
    required this.onGoogleReauthenticate,
    this.onDisplayNameSubmit,
    this.onSavedNumbersPressed,
    this.onSignOutPressed,
    this.onWinningRoundSubmit,
    this.initialWinningRound,
    this.isWinningRoundRegistered,
    this.useBottomSafeArea = true,
  });

  final ValueListenable<SessionState> session;
  final int savedNumbersCount;
  final int purchasedNumbersCount;
  final List<SavedLottoNumber> savedNumbers;
  final GoogleAuthSubmitted onGooglePressed;
  final EmailPasswordSubmitted onEmailLoginPressed;
  final EmailSignUpSubmitted onEmailSignUpPressed;
  final PasswordResetSubmitted onPasswordReset;
  final PasswordReauthenticationSubmitted onPasswordReauthenticate;
  final GoogleReauthenticationSubmitted onGoogleReauthenticate;
  final DisplayNameSubmitted? onDisplayNameSubmit;
  final VoidCallback? onSavedNumbersPressed;
  final VoidCallback? onSignOutPressed;
  final WinningRoundSubmitted? onWinningRoundSubmit;
  final int? initialWinningRound;
  final WinningRoundRegisteredCheck? isWinningRoundRegistered;
  final bool useBottomSafeArea;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF7F7F8),
      appBar: AppBar(
        title: const Text(
          '계정',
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
      body: AccountPageContent(
        session: session,
        savedNumbersCount: savedNumbersCount,
        purchasedNumbersCount: purchasedNumbersCount,
        savedNumbers: savedNumbers,
        onGooglePressed: onGooglePressed,
        onEmailLoginPressed: onEmailLoginPressed,
        onEmailSignUpPressed: onEmailSignUpPressed,
        onPasswordReset: onPasswordReset,
        onPasswordReauthenticate: onPasswordReauthenticate,
        onGoogleReauthenticate: onGoogleReauthenticate,
        onDisplayNameSubmit: onDisplayNameSubmit,
        onSavedNumbersPressed: onSavedNumbersPressed,
        onSignOutPressed: onSignOutPressed,
        onWinningRoundSubmit: onWinningRoundSubmit,
        initialWinningRound: initialWinningRound,
        isWinningRoundRegistered: isWinningRoundRegistered,
        useBottomSafeArea: useBottomSafeArea,
      ),
    );
  }
}

class AccountPageContent extends StatelessWidget {
  const AccountPageContent({
    super.key,
    required this.session,
    required this.savedNumbersCount,
    required this.purchasedNumbersCount,
    required this.savedNumbers,
    required this.onGooglePressed,
    required this.onEmailLoginPressed,
    required this.onEmailSignUpPressed,
    required this.onPasswordReset,
    required this.onPasswordReauthenticate,
    required this.onGoogleReauthenticate,
    this.onDisplayNameSubmit,
    this.onSavedNumbersPressed,
    this.onSignOutPressed,
    this.onWinningRoundSubmit,
    this.initialWinningRound,
    this.isWinningRoundRegistered,
    this.useBottomSafeArea = true,
  });

  final ValueListenable<SessionState> session;
  final int savedNumbersCount;
  final int purchasedNumbersCount;
  final List<SavedLottoNumber> savedNumbers;
  final GoogleAuthSubmitted onGooglePressed;
  final EmailPasswordSubmitted onEmailLoginPressed;
  final EmailSignUpSubmitted onEmailSignUpPressed;
  final PasswordResetSubmitted onPasswordReset;
  final PasswordReauthenticationSubmitted onPasswordReauthenticate;
  final GoogleReauthenticationSubmitted onGoogleReauthenticate;
  final DisplayNameSubmitted? onDisplayNameSubmit;
  final VoidCallback? onSavedNumbersPressed;
  final VoidCallback? onSignOutPressed;
  final WinningRoundSubmitted? onWinningRoundSubmit;
  final int? initialWinningRound;
  final WinningRoundRegisteredCheck? isWinningRoundRegistered;
  final bool useBottomSafeArea;

  static final _communityRepository = CommunityRepository();
  SessionState get _session => session.value;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<SessionState>(
      valueListenable: session,
      builder: (context, state, _) => SafeArea(
        top: false,
        bottom: useBottomSafeArea,
        child: PageContentWidth(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            children: [
              AccountProfileCard(
                isLoggedIn: state.isLoggedIn,
                displayName: state.displayName,
                email: state.email,
                photoUrl: state.photoUrl,
                onTap:
                    state.isLoggedIn ? () => _openProfilePage(context) : null,
              ),
              const SizedBox(height: 18),
              if (!state.isLoggedIn) ...[
                AppButton.primary(
                  icon: Icons.login,
                  label: '로그인',
                  onPressed: () => _openAuthFlow(context, AuthScreen.login),
                  height: 54,
                ),
                const SizedBox(height: 10),
                AppButton.neutral(
                  icon: Icons.person_add_alt_1_outlined,
                  label: '회원가입',
                  onPressed: () => _openAuthFlow(context, AuthScreen.signUp),
                  height: 54,
                ),
              ] else ...[
                if (state.isAdmin &&
                    onWinningRoundSubmit != null &&
                    initialWinningRound != null) ...[
                  _TemporaryAdminButton(
                    onPressed: () => _openWinningRoundAdminPage(context),
                  ),
                  const SizedBox(height: 10),
                ],
                const AccountSectionTitle(title: '나의 번호'),
                AccountActivityMenu(
                  items: [
                    AccountActivityMenuItemData(
                      icon: Icons.confirmation_number_outlined,
                      title: '저장한 번호',
                      trailingText: '$savedNumbersCount개',
                      onTap: _openSavedNumbers,
                    ),
                    AccountActivityMenuItemData(
                      icon: Icons.shopping_bag_outlined,
                      title: '구매한 번호',
                      trailingText: '$purchasedNumbersCount개',
                      onTap: () => _openPurchasedNumbersPage(context),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const AccountSectionTitle(title: '나의 활동'),
                AccountActivityMenu(
                  items: [
                    AccountActivityMenuItemData(
                      icon: Icons.article_outlined,
                      title: '내가 쓴 글',
                      onTap: () => _openMyPostsPage(context),
                    ),
                    AccountActivityMenuItemData(
                      icon: Icons.mode_comment_outlined,
                      title: '내 댓글',
                      onTap: () => _openMyCommentsPage(context),
                    ),
                    AccountActivityMenuItemData(
                      icon: Icons.favorite_border,
                      title: '내가 좋아요한 글',
                      onTap: () => _openLikedPostsPage(context),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Center(
                  child: TextButton.icon(
                    onPressed: onSignOutPressed,
                    icon: const Icon(Icons.logout, size: 17),
                    label: const Text('로그아웃'),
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
            ],
          ),
        ),
      ),
    );
  }

  void _openProfilePage(BuildContext context) {
    final userId = session.value.userId;
    final onSubmit = onDisplayNameSubmit;
    if (userId == null || onSubmit == null) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ProfilePage(
          session: session,
          userId: userId,
          onDisplayNameSubmit: onSubmit,
          onPasswordReauthenticate: onPasswordReauthenticate,
          onGoogleReauthenticate: onGoogleReauthenticate,
        ),
      ),
    );
  }

  void _openSavedNumbers() {
    onSavedNumbersPressed?.call();
  }

  void _openPurchasedNumbersPage(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PurchasedNumbersPage(savedNumbers: savedNumbers),
      ),
    );
  }

  void _openMyPostsPage(BuildContext context) {
    final userId = _session.userId;

    if (userId == null) {
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MyPostsPage(
          userId: userId,
          session: session,
          communityRepository: _communityRepository,
          onLoginRequired: () {
            if (context.mounted) _openAuthFlow(context, AuthScreen.login);
          },
        ),
      ),
    );
  }

  void _openLikedPostsPage(BuildContext context) {
    final userId = _session.userId;

    if (userId == null) {
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LikedPostsPage(
          userId: userId,
          session: session,
          communityRepository: _communityRepository,
          onLoginRequired: () {
            if (context.mounted) _openAuthFlow(context, AuthScreen.login);
          },
        ),
      ),
    );
  }

  void _openMyCommentsPage(BuildContext context) {
    final userId = _session.userId;

    if (userId == null) {
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MyCommentsPage(
          userId: userId,
          session: session,
          communityRepository: _communityRepository,
          onLoginRequired: () {
            if (context.mounted) _openAuthFlow(context, AuthScreen.login);
          },
        ),
      ),
    );
  }

  void _openAuthFlow(BuildContext context, AuthScreen initialScreen) {
    AuthFlow(
      onGoogleSubmit: onGooglePressed,
      onEmailLogin: onEmailLoginPressed,
      onEmailSignUp: onEmailSignUpPressed,
      onPasswordReset: onPasswordReset,
    ).open(context, initialScreen: initialScreen);
  }

  void _openWinningRoundAdminPage(BuildContext context) {
    if (!_session.isAdmin) return;
    final onSubmit = onWinningRoundSubmit;
    final initialRound = initialWinningRound;
    final isRegistered = isWinningRoundRegistered;

    if (onSubmit == null || initialRound == null || isRegistered == null) {
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WinningRoundAdminPage(
          initialRound: initialRound,
          isRoundRegistered: isRegistered,
          onSubmit: onSubmit,
        ),
      ),
    );
  }
}

class _TemporaryAdminButton extends StatelessWidget {
  const _TemporaryAdminButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.add_circle_outline, size: 18),
        label: const Text('당첨번호 등록'),
        style: TextButton.styleFrom(
          foregroundColor: greyColor,
          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
