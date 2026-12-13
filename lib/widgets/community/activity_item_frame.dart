import 'package:flutter/material.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/widgets/app_card.dart';

class ActivityItemFrame extends StatelessWidget {
  const ActivityItemFrame({
    super.key,
    required this.icon,
    required this.child,
    required this.onTap,
    this.crossAxisAlignment = CrossAxisAlignment.start,
  });

  final IconData icon;
  final Widget child;
  final VoidCallback onTap;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) => Material(
        color: whiteColor,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: AppCard(
            showShadow: false,
            child: Row(
              crossAxisAlignment: crossAxisAlignment,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: mainColor.withValues(alpha: 0.1),
                  ),
                  child: Icon(icon, color: mainColor, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(child: child),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right, color: greyColor, size: 20),
              ],
            ),
          ),
        ),
      );
}
