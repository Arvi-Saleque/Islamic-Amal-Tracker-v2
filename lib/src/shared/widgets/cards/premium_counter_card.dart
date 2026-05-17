import 'package:flutter/material.dart';
import '../indicators/premium_round_icon_badge.dart';
import 'premium_card.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumCounterCard extends StatelessWidget {
  const PremiumCounterCard({
    required this.value,
    required this.label,
    super.key,
    this.icon,
    this.accent,
    this.footer,
  });

  final String value;
  final String label;
  final IconData? icon;
  final Color? accent;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final effectiveAccent = accent ?? tokens.primaryAccent;

    return PremiumCard(
      accent: effectiveAccent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            PremiumRoundIconBadge(icon: icon!, accent: effectiveAccent),
            const SizedBox(height: AppSpacing.lg),
          ],
          Text(
            value,
            style: textTheme.displaySmall?.copyWith(
              color: effectiveAccent,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            label,
            style: textTheme.bodyMedium?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (footer != null) ...[
            const SizedBox(height: AppSpacing.lg),
            footer!,
          ],
        ],
      ),
    );
  }
}
