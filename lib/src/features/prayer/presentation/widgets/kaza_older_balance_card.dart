import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../data/kaza_repository.dart';
import '../../../../core/onboarding/domain/showcase_tour_id.dart';
import '../dialogs/edit_lifetime_backlog_dialog.dart';
import '../kaza_showcase.dart';
import '../providers/selected_kaza_date_controller.dart';
import '../providers/prayer_mutation_controller.dart';

class KazaOlderBalanceCard extends ConsumerWidget {
  const KazaOlderBalanceCard({
    required this.data,
    required this.selectedDate,
    super.key,
  });

  final KazaDashboardData data;
  final DateTime selectedDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    final trackersAsync = ref.watch(kazaTrackersProvider);
    final monthStart = DateTime(selectedDate.year, selectedDate.month);
    final kazaLogsAsync = ref.watch(kazaLogsForMonthProvider(monthStart));

    return trackersAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) =>
          Center(child: Text(l10n.commonSomethingWentWrong)),
      data: (trackers) {
        return kazaLogsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) =>
              Center(child: Text(l10n.commonSomethingWentWrong)),
          data: (kazaLogs) {
            // Calculate totals
            int totalPending = 0;
            for (final tracker in trackers) {
              totalPending += tracker.pendingCount;
            }

            // Using total completed this month from kazaLogs
            int completedThisMonth = 0;
            for (final log in kazaLogs) {
              completedThisMonth += log.count;
            }

            // Find most completed prayer this month
            String mostCompletedPrayer = '—';
            int mostCompletedCount = 0;
            final Map<String, int> completedMap = {};
            for (final log in kazaLogs) {
              completedMap[log.prayerName] =
                  (completedMap[log.prayerName] ?? 0) + log.count;
            }
            if (completedMap.isNotEmpty) {
              final mostCompletedEntry = completedMap.entries.reduce(
                (a, b) => a.value > b.value ? a : b,
              );
              mostCompletedPrayer = _localizePrayerName(
                context,
                mostCompletedEntry.key,
              );
              mostCompletedCount = mostCompletedEntry.value;
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header Section
                Container(
                  decoration: BoxDecoration(
                    color: tokens.cardBackground,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: Border.all(color: tokens.borderColor),
                  ),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: tokens.prayerAccent.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.layers_rounded,
                              color: tokens.prayerAccent,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.kazaLifetimeBacklogTab,
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                                Text(
                                  l10n.kazaOlderTrackerSubtitle,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: tokens.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          KazaShowcase.buildTarget(
                            context,
                            stepIndex: 1,
                            tourId: ShowcaseTourId.kazaLifetime,
                            child: IconButton(
                              onPressed: () {
                                EditLifetimeBacklogDialog.show(
                                  context,
                                  trackers,
                                );
                              },
                              icon: Icon(
                                Icons.edit_rounded,
                                color: tokens.textSecondary,
                                size: 20,
                              ),
                              tooltip: l10n.kazaOlderTrackerEditBalance,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Divider(height: 1, color: tokens.borderColor),
                      const SizedBox(height: AppSpacing.md),
                      KazaShowcase.buildTarget(
                        context,
                        stepIndex: 2,
                        tourId: ShowcaseTourId.kazaLifetime,
                        child: Row(
                          children: [
                            Expanded(
                              flex: 10,
                              child: _StatBlock(
                                icon: Icons.list_alt_rounded,
                                iconColor: tokens.prayerAccent,
                                label: l10n.kazaTotalOlderPending,
                                count: totalPending,
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 40,
                              color: tokens.borderColor,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              flex: 12,
                              child: _StatBlock(
                                icon: Icons.trending_up_rounded,
                                iconColor: tokens.success,
                                label: l10n.kazaCompletedOlderThisMonth,
                                count: completedThisMonth,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Prayer List
                KazaShowcase.buildTarget(
                  context,
                  stepIndex: 3,
                  tourId: ShowcaseTourId.kazaLifetime,
                  child: Column(
                    children:
                        [
                          PrayerName.fajr,
                          PrayerName.dhuhr,
                          PrayerName.asr,
                          PrayerName.maghrib,
                          PrayerName.isha,
                        ].map((prayer) {
                          final tracker = trackers
                              .where((t) => t.prayerName == prayer.value)
                              .firstOrNull;
                          final pendingCount = tracker?.pendingCount ?? 0;
                          final completedForPrayerThisMonth =
                              completedMap[prayer.value] ?? 0;
                          return _PrayerOlderBalanceCard(
                            prayer: prayer,
                            pendingCount: pendingCount,
                            completedThisMonth: completedForPrayerThisMonth,
                          );
                        }).toList(),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _localizePrayerName(BuildContext context, String prayerVal) {
    final l10n = AppLocalizations.of(context);
    switch (prayerVal) {
      case 'fajr':
        return l10n.fajr;
      case 'dhuhr':
        return l10n.dhuhr;
      case 'asr':
        return l10n.asr;
      case 'maghrib':
        return l10n.maghrib;
      case 'isha':
        return l10n.isha;
      default:
        return prayerVal;
    }
  }


}

class _StatBlock extends StatelessWidget {
  const _StatBlock({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.count,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 16, color: iconColor),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: textTheme.labelSmall?.copyWith(
                  color: tokens.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: AppTimeFormatter.localizeDigits(
                        count.toString(),
                        l10n.localeName,
                      ),
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: tokens.textPrimary,
                        height: 1.0,
                      ),
                    ),
                    TextSpan(
                      text: ' ${l10n.kazaPrayersCount}',
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PrayerOlderBalanceCard extends ConsumerWidget {
  const _PrayerOlderBalanceCard({
    required this.prayer,
    required this.pendingCount,
    required this.completedThisMonth,
  });

  final PrayerName prayer;
  final int pendingCount;
  final int completedThisMonth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: tokens.borderColor),
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: tokens.prayerAccent.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _getPrayerIcon(prayer),
              color: tokens.prayerAccent,
              size: 24,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _localizePrayerName(context, prayer),
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: tokens.textPrimary,
                  ),
                ),
                Text(
                  AppTimeFormatter.localizeDigits(
                    l10n.kazaPendingPrayers(pendingCount),
                    l10n.localeName,
                  ),
                  style: textTheme.labelSmall?.copyWith(
                    color: tokens.dangerColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${l10n.kazaDoneThisMonth}: ${AppTimeFormatter.localizeDigits(completedThisMonth.toString(), l10n.localeName)}',
                  style: textTheme.labelSmall?.copyWith(
                    color: tokens.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: pendingCount > 0 &&
                    !ref
                        .watch(prayerMutationControllerProvider)
                        .contains('kaza_older_${prayer.value}')
                ? () async {
                    await ref
                        .read(prayerMutationControllerProvider.notifier)
                        .runMutation(
                          context: context,
                          key: 'kaza_older_${prayer.value}',
                          action: () => ref
                              .read(kazaRepositoryProvider)
                              .incrementKaza(
                                prayerName: prayer.value,
                                date: DateTime.now(),
                              ),
                        );
                  }
                : null,
            icon: Icon(
              Icons.check_circle_outline_rounded,
              size: 16,
              color: pendingCount > 0
                  ? tokens.warningColor
                  : tokens.textSecondary,
            ),
            label: Text(
              l10n.kazaMarkOneDone,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: pendingCount > 0
                    ? tokens.warningColor
                    : tokens.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                height: 1.1,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(
                color: pendingCount > 0
                    ? tokens.warningColor.withValues(alpha: 0.5)
                    : tokens.borderColor,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              minimumSize: const Size(0, 36),
            ),
          ),
        ],
      ),
    );
  }

  String _localizePrayerName(BuildContext context, PrayerName prayer) {
    final l10n = AppLocalizations.of(context);
    switch (prayer) {
      case PrayerName.fajr:
        return l10n.fajr;
      case PrayerName.dhuhr:
        return l10n.dhuhr;
      case PrayerName.asr:
        return l10n.asr;
      case PrayerName.maghrib:
        return l10n.maghrib;
      case PrayerName.isha:
        return l10n.isha;
      default:
        return prayer.value;
    }
  }

  IconData _getPrayerIcon(PrayerName prayer) {
    switch (prayer) {
      case PrayerName.fajr:
        return Icons.brightness_4_outlined;
      case PrayerName.dhuhr:
        return Icons.light_mode_outlined;
      case PrayerName.asr:
        return Icons.wb_sunny_outlined;
      case PrayerName.maghrib:
        return Icons.nights_stay_outlined;
      case PrayerName.isha:
        return Icons.bedtime_outlined;
      default:
        return Icons.access_time;
    }
  }
}
