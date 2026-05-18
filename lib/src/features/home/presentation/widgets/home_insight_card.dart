import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../models/home_dashboard_data.dart';
import '../providers/home_dashboard_provider.dart';
import '../providers/home_insight_provider.dart';

/// Rule-based daily insight card that generates a contextually relevant message
/// from today's prayer / amal / dhikr progress, falling back to a rotating
/// static quote when data is unavailable.
class HomeInsightCard extends ConsumerWidget {
  const HomeInsightCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    final prayerAsync = ref.watch(homePrayerSummaryProvider);
    final amalAsync = ref.watch(homeAmalSummaryProvider);
    final dhikrAsync = ref.watch(homeDhikrSummaryProvider);
    final fallbackQuoteIndex = ref.watch(homeInsightProvider);

    final insightText = _resolveInsight(
      prayerAsync,
      amalAsync,
      dhikrAsync,
      homeInsightText(l10n, fallbackQuoteIndex),
      l10n,
    );

    return PremiumCard(
      accent: tokens.reportsAccent,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Left accent bar
            Container(
              width: 3,
              height: 48,
              decoration: BoxDecoration(
                color: tokens.reportsAccent,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Icon(
              Icons.format_quote_rounded,
              size: 28,
              color: tokens.reportsAccent,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    l10n.homeInsightTitle.toUpperCase(),
                    style: textTheme.labelSmall?.copyWith(
                      color: tokens.textMuted,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    insightText,
                    style: textTheme.bodyMedium?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w600,
                      height: AppLineHeights.comfortable,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(
              Icons.eco_outlined,
              size: AppIconSizes.lg,
              color: tokens.successColor,
            ),
          ],
        ),
      ),
    );
  }
}

/// Applies priority-ordered rules against today's progress data to produce a
/// contextual motivational message.  Falls back to [fallback] if all data
/// providers are still loading.
String _resolveInsight(
  AsyncValue<HomePrayerSummary> prayerAsync,
  AsyncValue<HomeAmalSummary> amalAsync,
  AsyncValue<HomeDhikrSummary> dhikrAsync,
  String fallback,
  AppLocalizations l10n,
) {
  final prayer = prayerAsync.asData?.value;
  final amal = amalAsync.asData?.value;
  final dhikr = dhikrAsync.asData?.value;

  // All providers still loading — show static quote.
  if (prayer == null && amal == null && dhikr == null) return fallback;

  // Rule 1: All prayers completed.
  if (prayer != null && prayer.total > 0 && prayer.completed == prayer.total) {
    return l10n.homeAllPrayersCompleted;
  }

  // Rule 2: Prayers still remaining.
  if (prayer != null && prayer.total > 0 && prayer.completed < prayer.total) {
    final remaining = prayer.total - prayer.completed;
    return l10n.homePrayersRemainingInsight(remaining);
  }

  // Rule 3: Amal ≥ 70 % complete.
  if (amal != null &&
      amal.total > 0 &&
      amal.completed >= (amal.total * 0.7).round()) {
    final left = amal.total - amal.completed;
    if (left == 0) return l10n.homeAllAmalCompleted;
    return l10n.homeAmalAlmostDoneInsight(left);
  }

  // Rule 4: All dhikr items finished.
  if (dhikr != null && dhikr.allItemsCompleted) {
    return l10n.homeDhikrDoneInsight;
  }

  // Rule 5: Nothing started at all.
  final prayerDone = prayer?.completed ?? 0;
  final amalDone = amal?.completed ?? 0;
  final dhikrDone = dhikr?.completedCount ?? 0;
  if (prayerDone == 0 && amalDone == 0 && dhikrDone == 0) {
    return l10n.homeStartWithSincerityInsight;
  }

  // Rule 6: Generic fallback — rotating static quote.
  return fallback;
}
