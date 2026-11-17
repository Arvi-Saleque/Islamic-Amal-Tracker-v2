import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_date_utils.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/takbir_ula_providers.dart';
import '../../domain/takbir_ula_streak.dart';

/// "তাকবীরে উলা: ১২/৪০ দিন" with today's count and the hadith (J4). Shown on
/// the prayer page for a man with the jamaat split on.
class TakbirUlaCard extends ConsumerWidget {
  const TakbirUlaCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final today = AppDateUtils.dateOnly(DateTime.now());
    final progress = ref.watch(takbirUlaProgressProvider(today)).value;
    if (progress == null) return const SizedBox.shrink();
    String n(int value) =>
        AppTimeFormatter.localizeDigits('$value', l10n.localeName);
    final days = progress.streakDays;

    return PremiumCard(
      key: const ValueKey('takbir-ula-card'),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                progress.reachedGoal
                    ? Icons.workspace_premium_rounded
                    : Icons.groups_rounded,
                color: tokens.prayerAccent,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  progress.reachedGoal
                      ? l10n.takbirUlaCardDone(n(days))
                      : l10n.takbirUlaCardTitle(n(days), n(takbirUlaGoalDays)),
                  style: textTheme.titleSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (days / takbirUlaGoalDays).clamp(0.0, 1.0),
              minHeight: 6,
              color: tokens.prayerAccent,
              backgroundColor: tokens.cardBackgroundSoft,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.takbirUlaCardToday(
              n(progress.todayCount),
              n(progress.todayTotal),
            ),
            style: textTheme.bodySmall?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.takbirUlaCardRule,
            style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.takbirUlaCardHadith,
            style: textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}
