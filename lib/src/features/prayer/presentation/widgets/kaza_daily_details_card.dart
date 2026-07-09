import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_date_utils.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../data/kaza_repository.dart';
import '../../data/prayer_repository.dart';
import '../providers/prayer_mutation_controller.dart';

class KazaDailyDetailsCard extends ConsumerWidget {
  const KazaDailyDetailsCard({
    required this.selectedDate,
    required this.logs,
    super.key,
  });

  final DateTime selectedDate;
  final List<PrayerLog> logs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    final DateFormat formatter = DateFormat('d MMMM y', l10n.localeName);
    final DateFormat dayFormatter = DateFormat('EEEE', l10n.localeName);

    // Calculate missed, completed, pending for the day
    int missed = 0;
    int completed = 0;
    int pending = 0;

    // Actually, "logs" contains the prayer logs for that day.
    // Wait, the daily kaza logs only have Missed and Kaza status typically, or No Record.
    for (final log in logs) {
      if (log.fardStatus == FardStatus.missed.value) {
        missed++;
        pending++; // If it's missed and not made up, it's pending
      } else if (log.fardStatus == FardStatus.kaza.value) {
        missed++; // It was originally missed
        completed++;
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: tokens.borderColor),
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: tokens.prayerAccent.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.calendar_month_outlined,
                  color: tokens.prayerAccent,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppTimeFormatter.localizeDigits(
                        formatter.format(selectedDate),
                        l10n.localeName,
                      ),
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: tokens.textPrimary,
                      ),
                    ),
                    Text(
                      dayFormatter.format(selectedDate),
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              _StatBadge(
                count: pending, // remaining missed
                label: l10n.missed,
                color: tokens.dangerColor,
              ),
              const SizedBox(width: AppSpacing.xs),
              _StatBadge(
                count: completed,
                label: l10n.completed,
                color: tokens.success,
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.lg),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.md),

          // List of prayers
          ...[
            PrayerName.fajr,
            PrayerName.dhuhr,
            PrayerName.asr,
            PrayerName.maghrib,
            PrayerName.isha,
          ].map((prayer) {
            final log = logs
                .where((l) => l.prayerName == prayer.value)
                .firstOrNull;
            return _DailyPrayerRow(
              prayer: prayer,
              log: log,
              selectedDate: selectedDate,
            );
          }),
        ],
      ),
    );
  }
}

class _StatBadge extends StatelessWidget {
  const _StatBadge({
    required this.count,
    required this.label,
    required this.color,
  });

  final int count;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        children: [
          Text(
            AppTimeFormatter.localizeDigits(count.toString(), l10n.localeName),
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
              height: 1.1,
            ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyPrayerRow extends ConsumerWidget {
  const _DailyPrayerRow({
    required this.prayer,
    required this.log,
    required this.selectedDate,
  });

  final PrayerName prayer;
  final PrayerLog? log;
  final DateTime selectedDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    final isMissed = log?.fardStatus == FardStatus.missed.value;
    final isKaza = log?.fardStatus == FardStatus.kaza.value;
    final isDone =
        log != null &&
        (log!.fardStatus == FardStatus.prayed.value ||
            log!.fardStatus == FardStatus.excused.value);
    final isPending =
        log == null || log?.fardStatus == FardStatus.notMarked.value;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(_getPrayerIcon(prayer), color: tokens.prayerAccent, size: 20),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              _localizePrayerName(context, prayer),
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: tokens.textPrimary,
              ),
            ),
          ),
          _StatusPill(
            isMissed: isMissed,
            isKaza: isKaza,
            isDone: isDone,
            isPending: isPending,
          ),
          const SizedBox(width: AppSpacing.sm),
          _buildAction(context, ref, isMissed, isKaza, isDone, isPending),
        ],
      ),
    );
  }

  Widget _buildAction(
    BuildContext context,
    WidgetRef ref,
    bool isMissed,
    bool isKaza,
    bool isDone,
    bool isPending,
  ) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    if (isDone || isPending || isKaza) {
      return Text(
        '—',
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: tokens.textMuted),
      );
    }

    // No Undo button needed.

    if (isMissed) {
      final mutatingKeys = ref.watch(prayerMutationControllerProvider);
      final isMutating = log != null && mutatingKeys.contains(log!.id);

      return OutlinedButton.icon(
        onPressed: isMutating || log == null
            ? null
            : () async {
                await ref
                    .read(prayerMutationControllerProvider.notifier)
                    .runMutation(
                      context: context,
                      key: log!.id,
                      action: () => ref
                          .read(prayerRepositoryProvider)
                          .updateFardStatus(
                            prayerLogId: log!.id,
                            fardStatus: FardStatus.kaza,
                          ),
                    );
              },
        icon: Icon(Icons.check, size: 16, color: tokens.dangerColor),
        label: Text(
          l10n.kazaCompleteAction,
          style: TextStyle(
            color: tokens.dangerColor,
            fontWeight: FontWeight.bold,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: tokens.dangerColor.withValues(alpha: 0.5)),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
          visualDensity: VisualDensity.compact,
        ),
      );
    }

    return const SizedBox();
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

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.isMissed,
    required this.isKaza,
    required this.isDone,
    required this.isPending,
  });

  final bool isMissed;
  final bool isKaza;
  final bool isDone;
  final bool isPending;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    Color color;
    String text;

    if (isMissed) {
      color = tokens.dangerColor;
      text = l10n.missed;
    } else if (isKaza) {
      color = tokens.success;
      text = l10n.completed;
    } else if (isDone) {
      color = tokens.success;
      text = l10n.done;
    } else {
      color = tokens.textMuted;
      text = l10n.pending;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 10,
        ),
      ),
    );
  }
}
