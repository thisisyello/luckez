import 'package:flutter/material.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/widgets/app_card.dart';
import 'package:luckez/widgets/account/profile_avatar.dart';

class AccountProfileCard extends StatelessWidget {
  const AccountProfileCard({
    super.key,
    required this.isLoggedIn,
    required this.displayName,
    required this.email,
    required this.photoUrl,
    required this.onTap,
  });

  final bool isLoggedIn;
  final String? displayName;
  final String? email;
  final String? photoUrl;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final title = isLoggedIn
        ? _displayText(displayName) ?? _displayText(email) ?? '익명'
        : '로그인이 필요해요';
    final subtitle = isLoggedIn
        ? _displayText(email) ?? '내 정보를 확인할 수 있어요'
        : '번호 저장과 내 번호 확인은 로그인 후 사용할 수 있어요';

    return Material(
      color: surfaceColor,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AppCard(
          showShadow: false,
          child: Row(
            children: [
              ProfileAvatar(
                photoUrl: isLoggedIn ? photoUrl : null,
                size: 44,
                iconSize: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: blackColor,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: greyColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (isLoggedIn) ...[
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right,
                  color: greyColor,
                  size: 20,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String? _displayText(String? value) {
    final trimmed = value?.trim();

    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }

    return trimmed;
  }
}
