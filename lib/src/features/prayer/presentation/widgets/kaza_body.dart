import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_date_utils.dart';
import '../../../../shared/providers/minute_ticker_provider.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import 'kaza_date_switcher.dart';
import 'kaza_encouragement_card.dart';
import 'kaza_estimate_card.dart';
import 'kaza_helpers.dart';
import 'kaza_prayer_row.dart';
import 'kaza_summary_card.dart';

class KazaBody extends ConsumerWidget {
  const KazaBody({
    required this.trackers,
    required this.logs,
    required this.selectedDate,
    super.key,
  });

  final List<KazaTracker> trackers;
  final List<KazaLog> logs;
  final DateTime selectedDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final totalPending = trackers.fold<int>(
      0,
      (sum, t) => sum + t.pendingCount,
    );
    final now = ref.watch(minuteTickerProvider);
    final isToday = AppDateUtils.isSameDate(selectedDate, now);

    final logCountByPrayer = {
      for (final log in logs) log.prayerName: log.count,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PremiumScreenHeader(
          title: l10n.kazaManager,
          subtitle: l10n.kazaManagerSubtitle,
          icon: Icons.history_edu_rounded,
          accent: context.tokens.prayerAccent,
          leading: PremiumSquareIconButton(
            icon: Icons.arrow_back_ios_new_rounded,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => Navigator.of(context).pop(),
            color: context.tokens.prayerAccent,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        KazaSummaryCard(totalPending: totalPending),
        const SizedBox(height: AppSpacing.lg),
        KazaDateSwitcher(date: selectedDate),
        const SizedBox(height: AppSpacing.lg),
        _KazaChecklistTitle(
          title: isToday ? l10n.kazaTodayMakeup : l10n.kazaTodayMakeup,
        ),
        const SizedBox(height: AppSpacing.md),
        for (final tracker in sortedKazaTrackers(trackers))
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: KazaPrayerRow(
              tracker: tracker,
              todayCount: logCountByPrayer[tracker.prayerName] ?? 0,
              selectedDate: selectedDate,
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        KazaEstimateCard(trackers: trackers),
        const SizedBox(height: AppSpacing.lg),
        const KazaEncouragementCard(),
      ],
    );
  }
}

class _KazaChecklistTitle extends StatelessWidget {
  const _KazaChecklistTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return Row(
      children: [
        Icon(Icons.mosque_outlined, color: tokens.prayer, size: 18),
        const SizedBox(width: AppSpacing.sm),
        Text(
          title,
          style: textTheme.titleSmall?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}
