import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';

class OnboardingInfoCard extends StatelessWidget {
  const OnboardingInfoCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.accent,
    super.key,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return PremiumCard(
      accent: accent,
      glow: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PremiumRoundIconBadge(
            icon: icon,
            accent: accent,
            size: AppIconSizes.summary,
            iconSize: AppIconSizes.lg,
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.headlineSmall?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            description,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: tokens.textSecondary,
              height: AppLineHeights.relaxed,
            ),
          ),
        ],
      ),
    );
  }
}
