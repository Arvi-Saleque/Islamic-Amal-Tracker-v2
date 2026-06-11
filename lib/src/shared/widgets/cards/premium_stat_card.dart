import 'package:flutter/material.dart';
import '../indicators/premium_round_icon_badge.dart';
import 'premium_card.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumStatCard extends StatelessWidget {
  const PremiumStatCard({
    required this.icon,
    required this.title,
    required this.value,
    super.key,
    this.subtitle,
    this.accent,
  });

  final IconData icon;
  final String title;
  final String value;
  final String? subtitle;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final effectiveAccent = accent ?? tokens.primaryAccent;

    return PremiumCard(
      accent: effectiveAccent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          PremiumRoundIconBadge(icon: icon, accent: effectiveAccent),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    subtitle!,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Text(
            value,
            style: textTheme.titleLarge?.copyWith(
              color: effectiveAccent,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
