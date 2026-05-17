import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/reports_repository.dart';

class ReportStreakCard extends StatelessWidget {
  const ReportStreakCard({required this.streak, super.key});

  final StreakReport streak;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return PremiumCard(
      accent: tokens.amal,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          PremiumRoundBadge(
            icon: Icons.local_fire_department_rounded,
            color: tokens.amal,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.comebackStreak,
                  style: textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.bestStretchValue(streak.bestDays),
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Text(
            l10n.daysCount(streak.currentDays),
            style: textTheme.titleLarge?.copyWith(
              color: tokens.amal,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
