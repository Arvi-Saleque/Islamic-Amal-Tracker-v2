import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../data/kaza_repository.dart';
import '../providers/selected_kaza_date_controller.dart';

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
      error: (error, stack) => Center(child: Text('Error: $error')),
      data: (trackers) {
        return kazaLogsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Center(child: Text('Error: $error')),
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
              completedMap[log.prayerName] = (completedMap[log.prayerName] ?? 0) + log.count;
            }
        if (completedMap.isNotEmpty) {
          final mostCompletedEntry = completedMap.entries.reduce((a, b) => a.value > b.value ? a : b);
          mostCompletedPrayer = _localizePrayerName(context, mostCompletedEntry.key);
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
                              'Lifetime Kaza Balance',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: tokens.textPrimary,
                              ),
                            ),
                            Text(
                              'Missed more than 31 days ago',
                              style: textTheme.bodySmall?.copyWith(
                                color: tokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Divider(height: 1, color: tokens.borderColor),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        flex: 10,
                        child: _StatBlock(
                          icon: Icons.list_alt_rounded,
                          iconColor: tokens.prayerAccent,
                          label: 'Total older pending',
                          count: totalPending,
                        ),
                      ),
                      Container(width: 1, height: 40, color: tokens.borderColor),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        flex: 12,
                        child: _StatBlock(
                          icon: Icons.trending_up_rounded,
                          iconColor: tokens.success,
                          label: 'Completed this month (from older)',
                          count: completedThisMonth,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Prayer List
            ...[
              PrayerName.fajr,
              PrayerName.dhuhr,
              PrayerName.asr,
              PrayerName.maghrib,
              PrayerName.isha,
            ].map((prayer) {
              final tracker = trackers.firstWhere((t) => t.prayerName == prayer.value, orElse: () => _emptyTracker(prayer));
              final completedForPrayerThisMonth = completedMap[prayer.value] ?? 0;
              return _PrayerOlderBalanceCard(
                prayer: prayer,
                pendingCount: tracker.pendingCount,
                completedThisMonth: completedForPrayerThisMonth,
              );
            }),

            const SizedBox(height: AppSpacing.md),

            // Bottom Summary Card
            Container(
              decoration: BoxDecoration(
                color: tokens.cardBackgroundSoft,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: tokens.borderColor),
              ),
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'This Month Summary (from older balance)',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _BottomSummaryItem(
                          icon: Icons.arrow_downward_rounded,
                          label: 'Older backlog reduced',
                          valueText: AppTimeFormatter.localizeDigits('$completedThisMonth', l10n.localeName),
                          subtitle: 'prayers',
                        ),
                      ),
                      Container(width: 1, height: 40, color: tokens.borderColor),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                          child: _BottomSummaryItem(
                            icon: Icons.star_border_rounded,
                            label: 'Most completed',
                            valueText: mostCompletedPrayer,
                            subtitle: '(${AppTimeFormatter.localizeDigits('$mostCompletedCount', l10n.localeName)} prayers)',
                          ),
                        ),
                      ),
                      Container(width: 1, height: 40, color: tokens.borderColor),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: AppSpacing.sm),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: _BottomSummaryItem(
                                  icon: Icons.layers_rounded,
                                  label: 'Current older balance',
                                  valueText: AppTimeFormatter.localizeDigits('$totalPending', l10n.localeName),
                                  subtitle: 'prayers',
                                ),
                              ),
                              Icon(Icons.chevron_right_rounded, color: tokens.textSecondary, size: 20),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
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
      case 'fajr': return l10n.fajr;
      case 'dhuhr': return l10n.dhuhr;
      case 'asr': return l10n.asr;
      case 'maghrib': return l10n.maghrib;
      case 'isha': return l10n.isha;
      default: return prayerVal;
    }
  }

  dynamic _emptyTracker(PrayerName prayer) {
    // A stub to prevent crashes if tracker is missing.
    // In real app, trackers are guaranteed to exist due to bootstrap.
    return (prayerName: prayer.value, pendingCount: 0);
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
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: AppTimeFormatter.localizeDigits(count.toString(), l10n.localeName),
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: tokens.textPrimary,
                        height: 1.0,
                      ),
                    ),
                    TextSpan(
                      text: ' prayers',
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w600,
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
                  '${AppTimeFormatter.localizeDigits(pendingCount.toString(), l10n.localeName)} prayers pending',
                  style: textTheme.labelSmall?.copyWith(
                    color: tokens.dangerColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Completed this month: ${AppTimeFormatter.localizeDigits(completedThisMonth.toString(), l10n.localeName)}',
                  style: textTheme.labelSmall?.copyWith(
                    color: tokens.success,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: () {
              if (pendingCount > 0) {
                ref.read(kazaRepositoryProvider).incrementKaza(
                  prayerName: prayer.value,
                  date: DateTime.now(),
                );
              }
            },
            icon: Icon(Icons.check_circle_outline_rounded, size: 16, color: tokens.warningColor),
            label: Text(
              'Mark 1 as\ndone',
              textAlign: TextAlign.center,
              style: TextStyle(color: tokens.warningColor, fontSize: 10, fontWeight: FontWeight.bold, height: 1.1),
            ),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: tokens.warningColor.withValues(alpha: 0.5)),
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
      case PrayerName.fajr: return l10n.fajr;
      case PrayerName.dhuhr: return l10n.dhuhr;
      case PrayerName.asr: return l10n.asr;
      case PrayerName.maghrib: return l10n.maghrib;
      case PrayerName.isha: return l10n.isha;
      default: return prayer.value;
    }
  }

  IconData _getPrayerIcon(PrayerName prayer) {
    switch (prayer) {
      case PrayerName.fajr: return Icons.brightness_4_outlined;
      case PrayerName.dhuhr: return Icons.light_mode_outlined;
      case PrayerName.asr: return Icons.wb_sunny_outlined;
      case PrayerName.maghrib: return Icons.nights_stay_outlined;
      case PrayerName.isha: return Icons.bedtime_outlined;
      default: return Icons.access_time;
    }
  }
}

class _BottomSummaryItem extends StatelessWidget {
  const _BottomSummaryItem({
    required this.icon,
    required this.label,
    required this.valueText,
    required this.subtitle,
  });

  final IconData icon;
  final String label;
  final String valueText;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: tokens.textSecondary),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                label,
                style: textTheme.labelSmall?.copyWith(
                  color: tokens.textSecondary,
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  height: 1.1,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          valueText,
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: tokens.textPrimary,
            height: 1.1,
          ),
        ),
        Text(
          subtitle,
          style: textTheme.bodySmall?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}
