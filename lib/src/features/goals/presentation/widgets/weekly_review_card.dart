import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/goals_repository.dart';
import '../providers/weekly_review_providers.dart';
import '../sheets/weekly_review_sheet.dart';

/// "This week's review" on the review day and the day after, until the
/// review is finished or put away ("Not this week").
class WeeklyReviewCard extends ConsumerWidget {
  const WeeklyReviewCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(weeklyReviewCardVisibleProvider)) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final week = ref.watch(currentReviewWeekProvider);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: PremiumCard(
        accent: tokens.primaryAccent,
        glow: true,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.fact_check_rounded, color: tokens.primaryAccent),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.weeklyReviewCardTitle,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              weeklyReviewRangeLabel(context, week),
              style: textTheme.bodySmall?.copyWith(color: tokens.textMuted),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.weeklyReviewCardBody,
              style: textTheme.bodyMedium?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                PremiumPillButton(
                  label: l10n.weeklyReviewStart,
                  leadingIcon: Icons.play_arrow_rounded,
                  accentColor: tokens.primaryAccent,
                  onPressed: () => showWeeklyReviewSheet(context, week),
                ),
                const SizedBox(width: AppSpacing.sm),
                TextButton(
                  onPressed: () => ref
                      .read(goalsRepositoryProvider)
                      .dismissReviewWeek(week.start),
                  child: Text(l10n.weeklyReviewNotThisWeek),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
