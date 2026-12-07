import 'package:flutter/material.dart';
import 'package:luckez/theme/app_colors.dart';
import 'package:luckez/widgets/app_card.dart';

class AccountSectionTitle extends StatelessWidget {
  const AccountSectionTitle({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Row(
        children: [
          const Expanded(child: Divider(color: Color(0xffE8E8E8))),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              title,
              style: const TextStyle(
                color: greyColor,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const Expanded(child: Divider(color: Color(0xffE8E8E8))),
        ],
      ),
    );
  }
}

class AccountActivityMenuItemData {
  const AccountActivityMenuItemData({
    required this.icon,
    required this.title,
    required this.onTap,
    this.trailingText,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final String? trailingText;
}

class AccountActivityMenu extends StatelessWidget {
  const AccountActivityMenu({super.key, required this.items});

  final List<AccountActivityMenuItemData> items;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      showShadow: false,
      child: Column(
        children: [
          for (var index = 0; index < items.length; index++) ...[
            _AccountActivityMenuItem(item: items[index]),
            if (index != items.length - 1)
              const Divider(
                height: 1,
                indent: 56,
                color: Color(0xffEEEEEE),
              ),
          ],
        ],
      ),
    );
  }
}

class _AccountActivityMenuItem extends StatelessWidget {
  const _AccountActivityMenuItem({required this.item});

  final AccountActivityMenuItemData item;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: item.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          children: [
            Icon(
              item.icon,
              color: textPrimaryColor,
              size: 20,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                item.title,
                style: const TextStyle(
                  color: blackColor,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (item.trailingText != null) ...[
              Text(
                item.trailingText!,
                style: const TextStyle(
                  color: greyColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
            ],
            const Icon(
              Icons.chevron_right,
              color: greyColor,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
