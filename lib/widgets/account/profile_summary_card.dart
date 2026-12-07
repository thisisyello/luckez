import 'package:flutter/material.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/widgets/app_card.dart';
import 'package:luckez/widgets/account/profile_avatar.dart';

class ProfileSummaryCard extends StatelessWidget {
  const ProfileSummaryCard({
    super.key,
    required this.name,
    required this.email,
    required this.photoUrl,
    required this.onEditName,
  });

  final String name;
  final String email;
  final String? photoUrl;
  final VoidCallback? onEditName;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      showShadow: false,
      child: Column(
        children: [
          ProfileAvatar(photoUrl: photoUrl, size: 72),
          const SizedBox(height: 14),
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: blackColor,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            email,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: greyColor,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          TextButton.icon(
            onPressed: onEditName,
            icon: const Icon(Icons.edit_outlined, size: 17),
            label: const Text('이름 수정'),
            style: TextButton.styleFrom(
              foregroundColor: mainColor,
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
