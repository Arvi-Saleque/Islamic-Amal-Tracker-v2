import 'package:flutter/material.dart';
import '../cards/premium_card.dart';
import '../indicators/premium_round_icon_badge.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumErrorCard extends StatelessWidget {
  const PremiumErrorCard({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return PremiumCard(
      accent: tokens.dangerColor,
      child: Row(
        children: [
          PremiumRoundIconBadge(
            icon: Icons.error_outline_rounded,
            accent: tokens.dangerColor,
            size: AppIconSizes.xl,
            iconSize: AppIconSizes.md,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              message,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
