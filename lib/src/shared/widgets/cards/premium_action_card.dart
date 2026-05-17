import 'package:flutter/material.dart';
import '../indicators/premium_round_icon_badge.dart';
import 'premium_list_card.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumActionCard extends StatelessWidget {
  const PremiumActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
    this.accent,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final effectiveAccent = accent ?? tokens.primaryAccent;

    return PremiumListCard(
      leading: PremiumRoundIconBadge(icon: icon, accent: effectiveAccent),
      title: title,
      subtitle: subtitle,
      accent: effectiveAccent,
      onTap: onTap,
      trailing: Icon(Icons.chevron_right_rounded, color: tokens.textSecondary),
    );
  }
}
