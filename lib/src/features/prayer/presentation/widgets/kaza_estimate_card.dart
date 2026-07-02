import 'package:flutter/material.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import 'kaza_helpers.dart';

class KazaEstimateCard extends StatelessWidget {
  const KazaEstimateCard({required this.trackers, super.key});

  final List<KazaTracker> trackers;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    final anyPending = trackers.any((t) => t.pendingCount > 0);
    if (!anyPending) return const SizedBox.shrink();

    return kazaPanelCard(
      context,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.timeline_rounded,
                  color: tokens.prayer,
                  size: AppIconSizes.md,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  l10n.kazaEstimate,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            for (final tracker in sortedKazaTrackers(trackers))
              if (tracker.pendingCount > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _EstimateRow(tracker: tracker),
                ),
          ],
        ),
      ),
    );
  }
}

class _EstimateRow extends StatelessWidget {
  const _EstimateRow({required this.tracker});

  final KazaTracker tracker;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    final prayerLabel = kazaPrayerLabel(l10n, tracker.prayerName);

    String estimateText;
    if (tracker.dailyTarget == null || tracker.dailyTarget! <= 0) {
      estimateText = l10n.kazaEstimateNoTarget;
    } else {
      final days = (tracker.pendingCount / tracker.dailyTarget!).ceil();
      estimateText = AppTimeFormatter.localizeDigits(
        l10n.kazaEstimateDays(days),
        l10n.localeName,
      );
    }

    return Row(
      children: [
        SizedBox(
          width: AppIconSizes.listLabel,
          child: Text(
            prayerLabel,
            style: textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
          ),
        ),
        Expanded(
          child: Text(
            estimateText,
            style: textTheme.bodySmall?.copyWith(
              color: tracker.dailyTarget != null
                  ? tokens.prayer
                  : colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
