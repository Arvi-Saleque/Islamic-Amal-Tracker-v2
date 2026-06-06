import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';

class SettingsMenuCard extends StatelessWidget {
  const SettingsMenuCard({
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
    final textTheme = Theme.of(context).textTheme;
    final effectiveAccent = accent ?? tokens.primaryAccent;

    return PremiumCard(
      onTap: onTap,
      accent: effectiveAccent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          PremiumRoundIconBadge(
            icon: icon,
            accent: effectiveAccent,
            size: AppIconSizes.action,
            iconSize: AppIconSizes.md,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                    height: AppLineHeights.normal,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Icon(
            Icons.chevron_right_rounded,
            color: tokens.textMuted,
            size: AppIconSizes.lg,
          ),
        ],
      ),
    );
  }
}
