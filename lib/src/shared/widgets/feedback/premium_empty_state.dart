import 'package:flutter/material.dart';
import '../cards/premium_card.dart';
import '../indicators/premium_round_icon_badge.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumEmptyState extends StatelessWidget {
  const PremiumEmptyState({
    required this.icon,
    required this.title,
    required this.body,
    super.key,
    this.accentColor,
    this.action,
  });

  final IconData icon;
  final String title;
  final String body;
  final Color? accentColor;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = accentColor ?? tokens.primaryAccent;

    return PremiumCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PremiumRoundIconBadge(icon: icon, accent: accent),
          const SizedBox(height: AppSpacing.lg),
          Text(
            title,
            style: textTheme.titleLarge?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            body,
            style: textTheme.bodyMedium?.copyWith(
              color: tokens.textSecondary,
              height: AppLineHeights.normal,
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: AppSpacing.lg),
            action!,
          ],
        ],
      ),
    );
  }
}
