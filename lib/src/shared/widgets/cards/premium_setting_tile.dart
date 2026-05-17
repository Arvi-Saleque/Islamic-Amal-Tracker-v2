import 'package:flutter/material.dart';
import '../indicators/premium_round_icon_badge.dart';
import 'premium_list_card.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumSettingTile extends StatelessWidget {
  const PremiumSettingTile({
    required this.icon,
    required this.title,
    super.key,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.accent,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final effectiveAccent = accent ?? context.tokens.settingsAccent;

    return PremiumListCard(
      leading: PremiumRoundIconBadge(
        icon: icon,
        accent: effectiveAccent,
        size: AppIconSizes.badge,
      ),
      title: title,
      subtitle: subtitle,
      trailing: trailing,
      onTap: onTap,
      accent: effectiveAccent,
    );
  }
}
