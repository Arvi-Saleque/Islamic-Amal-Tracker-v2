import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme_tokens.dart';

/// Displays a streak count with a flame icon, styled as a pill chip.
class HomeStreakChip extends StatelessWidget {
  const HomeStreakChip({required this.streakDays, super.key});

  final int streakDays;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: tokens.warningColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: tokens.warningColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_fire_department_rounded,
            color: tokens.warningColor,
            size: AppIconSizes.sm,
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            '$streakDays day${streakDays == 1 ? '' : 's'}',
            style: textTheme.labelSmall?.copyWith(
              color: tokens.warningColor,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
