import 'package:flutter/material.dart';
import 'package:luckez/theme/app_colors.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.photoUrl,
    required this.size,
    this.iconSize,
  });

  final String? photoUrl;
  final double size;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final url = photoUrl?.trim();

    if (url != null && url.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          url,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              _FallbackAvatar(size: size, iconSize: iconSize),
        ),
      );
    }

    return _FallbackAvatar(size: size, iconSize: iconSize);
  }
}

class _FallbackAvatar extends StatelessWidget {
  const _FallbackAvatar({required this.size, this.iconSize});

  final double size;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: mainColor.withValues(alpha: 0.12),
      ),
      child: Icon(
        Icons.account_circle_outlined,
        color: mainColor,
        size: iconSize ?? size * 0.56,
      ),
    );
  }
}
