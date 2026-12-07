import 'package:flutter/material.dart';
import 'package:luckez/models/auth_callbacks.dart';
import 'package:luckez/models/lotto_winning_round.dart';
import 'package:luckez/models/saved_lotto_number.dart';
import 'package:luckez/pages/liked_posts_page.dart';
import 'package:luckez/pages/login_page.dart';
import 'package:luckez/pages/my_comments_page.dart';
import 'package:luckez/pages/my_posts_page.dart';
import 'package:luckez/pages/profile_page.dart';
import 'package:luckez/pages/purchased_numbers_page.dart';
import 'package:luckez/pages/sign_up_page.dart';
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
    required this.isLoggedIn,
    required this.savedNumbersCount,
    required this.purchasedNumbersCount,
    required this.savedNumbers,
    required this.currentUserId,
    required this.currentUserName,
    required this.currentUserEmail,
    required this.currentUserPhotoUrl,
    required this.isAdmin,
    required this.onGooglePressed,
    required this.onEmailLoginPressed,
    required this.onEmailSignUpPressed,
    this.onDisplayNameSubmit,
    this.onSavedNumbersPressed,
    this.onSignOutPressed,
    this.onWinningRoundSubmit,
    this.initialWinningRound,
    this.isWinningRoundRegistered,
    this.useBottomSafeArea = true,
  });

  final bool isLoggedIn;
  final int savedNumbersCount;
  final int purchasedNumbersCount;
  final List<SavedLottoNumber> savedNumbers;
  final String? currentUserId;
  final String? currentUserName;
  final String? currentUserEmail;
  final String? currentUserPhotoUrl;
  final bool isAdmin;
  final GoogleAuthSubmitted onGooglePressed;
  final EmailPasswordSubmitted onEmailLoginPressed;
  final EmailSignUpSubmitted onEmailSignUpPressed;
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
        isLoggedIn: isLoggedIn,
        savedNumbersCount: savedNumbersCount,
        purchasedNumbersCount: purchasedNumbersCount,
        savedNumbers: savedNumbers,
        currentUserId: currentUserId,
        currentUserName: currentUserName,
        currentUserEmail: currentUserEmail,
        currentUserPhotoUrl: currentUserPhotoUrl,
        isAdmin: isAdmin,
        onGooglePressed: onGooglePressed,
        onEmailLoginPressed: onEmailLoginPressed,
        onEmailSignUpPressed: onEmailSignUpPressed,
        onDisplayNameSubmit: onDisplayNameSubmit,
        onSavedNumbersPressed: onSavedNumbersPressed,
        onSignOutPressed: onSignOutPressed,
        onWinningRoundSubmit: onWinningRoundSubmit,
        initialWinningRound: initialWinningRound,
        isWinningRoundRegistered: isWinningRoundRegistered,
      ),
    );
  }
}

class AccountPageContent extends StatefulWidget {
  const AccountPageContent({
    super.key,
    required this.isLoggedIn,
    required this.savedNumbersCount,
    required this.purchasedNumbersCount,
    required this.savedNumbers,
    required this.currentUserId,
    required this.currentUserName,
    required this.currentUserEmail,
    required this.currentUserPhotoUrl,
    required this.isAdmin,
    required this.onGooglePressed,
    required this.onEmailLoginPressed,
    required this.onEmailSignUpPressed,
    this.onDisplayNameSubmit,
    this.onSavedNumbersPressed,
    this.onSignOutPressed,
    this.onWinningRoundSubmit,
    this.initialWinningRound,
    this.isWinningRoundRegistered,
    this.useBottomSafeArea = true,
  });

  final bool isLoggedIn;
  final int savedNumbersCount;
  final int purchasedNumbersCount;
  final List<SavedLottoNumber> savedNumbers;
  final String? currentUserId;
  final String? currentUserName;
  final String? currentUserEmail;
  final String? currentUserPhotoUrl;
  final bool isAdmin;
  final GoogleAuthSubmitted onGooglePressed;
  final EmailPasswordSubmitted onEmailLoginPressed;
  final EmailSignUpSubmitted onEmailSignUpPressed;
  final DisplayNameSubmitted? onDisplayNameSubmit;
  final VoidCallback? onSavedNumbersPressed;
  final VoidCallback? onSignOutPressed;
  final WinningRoundSubmitted? onWinningRoundSubmit;
  final int? initialWinningRound;
  final WinningRoundRegisteredCheck? isWinningRoundRegistered;
  final bool useBottomSafeArea;

  @override
  State<AccountPageContent> createState() => _AccountPageContentState();
}

class _AccountPageContentState extends State<AccountPageContent> {
  static final _communityRepository = CommunityRepository();
  late String? currentDisplayName;

  @override
  void initState() {
    super.initState();
    currentDisplayName = widget.currentUserName;
  }

  @override
  void didUpdateWidget(AccountPageContent oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.currentUserName != widget.currentUserName) {
      currentDisplayName = widget.currentUserName;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: widget.useBottomSafeArea,
      child: PageContentWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          children: [
            AccountProfileCard(
              isLoggedIn: widget.isLoggedIn,
              displayName: currentDisplayName,
              email: widget.currentUserEmail,
              photoUrl: widget.currentUserPhotoUrl,
              onTap: widget.isLoggedIn ? () => _openProfilePage(context) : null,
            ),
            const SizedBox(height: 18),
            if (!widget.isLoggedIn) ...[
              AppButton.primary(
                icon: Icons.login,
                label: '로그인',
                onPressed: () => _openLoginPage(context),
                height: 54,
              ),
              const SizedBox(height: 10),
              AppButton.neutral(
                icon: Icons.person_add_alt_1_outlined,
                label: '회원가입',
                onPressed: () => _openSignUpPage(context),
                height: 54,
              ),
            ] else ...[
              if (widget.onWinningRoundSubmit != null &&
                  widget.initialWinningRound != null) ...[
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
                    trailingText: '${widget.savedNumbersCount}개',
                    onTap: _openSavedNumbers,
                  ),
                  AccountActivityMenuItemData(
                    icon: Icons.shopping_bag_outlined,
                    title: '구매한 번호',
                    trailingText: '${widget.purchasedNumbersCount}개',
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
                  onPressed: widget.onSignOutPressed,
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
    );
  }

  Future<void> _openProfilePage(BuildContext context) async {
    final userId = widget.currentUserId;
    final onSubmit = widget.onDisplayNameSubmit;

    if (userId == null || onSubmit == null) {
      return;
    }

    final updatedName = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => ProfilePage(
          userId: userId,
          displayName: currentDisplayName,
          email: widget.currentUserEmail,
          photoUrl: widget.currentUserPhotoUrl,
          role: widget.isAdmin ? 'admin' : 'user',
          onDisplayNameSubmit: onSubmit,
        ),
      ),
    );

    if (!mounted || updatedName == null || updatedName.trim().isEmpty) {
      return;
    }

    setState(() {
      currentDisplayName = updatedName.trim();
    });
  }

  void _openSavedNumbers() {
    widget.onSavedNumbersPressed?.call();
  }

  void _openPurchasedNumbersPage(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PurchasedNumbersPage(savedNumbers: widget.savedNumbers),
      ),
    );
  }

  void _openMyPostsPage(BuildContext context) {
    final userId = widget.currentUserId;

    if (userId == null) {
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MyPostsPage(
          userId: userId,
          currentUserName: currentDisplayName,
          isAdmin: widget.isAdmin,
          communityRepository: _communityRepository,
          onLoginRequired: () {},
        ),
      ),
    );
  }

  void _openLikedPostsPage(BuildContext context) {
    final userId = widget.currentUserId;

    if (userId == null) {
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LikedPostsPage(
          userId: userId,
          currentUserName: currentDisplayName,
          isAdmin: widget.isAdmin,
          communityRepository: _communityRepository,
          onLoginRequired: () {},
        ),
      ),
    );
  }

  void _openMyCommentsPage(BuildContext context) {
    final userId = widget.currentUserId;

    if (userId == null) {
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MyCommentsPage(
          userId: userId,
          currentUserName: currentDisplayName,
          isAdmin: widget.isAdmin,
          communityRepository: _communityRepository,
          onLoginRequired: () {},
        ),
      ),
    );
  }

  void _openLoginPage(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LoginPage(
          onSubmit: widget.onEmailLoginPressed,
          onGooglePressed: widget.onGooglePressed,
          onSignUpPressed: () {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (_) => SignUpPage(
                  onGooglePressed: widget.onGooglePressed,
                  onEmailSubmit: widget.onEmailSignUpPressed,
                  onLoginPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => LoginPage(
                          onSubmit: widget.onEmailLoginPressed,
                          onGooglePressed: widget.onGooglePressed,
                          onSignUpPressed: () => _openSignUpPage(context),
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _openWinningRoundAdminPage(BuildContext context) {
    final onSubmit = widget.onWinningRoundSubmit;
    final initialRound = widget.initialWinningRound;
    final isRegistered = widget.isWinningRoundRegistered;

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

  void _openSignUpPage(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SignUpPage(
          onGooglePressed: widget.onGooglePressed,
          onEmailSubmit: widget.onEmailSignUpPressed,
          onLoginPressed: () {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (_) => LoginPage(
                  onSubmit: widget.onEmailLoginPressed,
                  onGooglePressed: widget.onGooglePressed,
                  onSignUpPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => SignUpPage(
                          onGooglePressed: widget.onGooglePressed,
                          onEmailSubmit: widget.onEmailSignUpPressed,
                          onLoginPressed: () => _openLoginPage(context),
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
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
