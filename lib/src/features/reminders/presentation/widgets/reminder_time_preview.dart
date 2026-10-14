import 'package:flutter/material.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/app_time_formatter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_date_utils.dart';
import '../../../prayer/data/jamaah_settings_repository.dart';
import '../../../prayer/data/prayer_time_anchor.dart';
import '../../../prayer/data/prayer_time_models.dart';
import '../../../prayer/data/prayer_time_service.dart';
import '../../../prayer/data/prayer_time_zone.dart';
import '../controllers/reminder_form_controller.dart';
import '../models/reminder_mode.dart';
import 'reminder_schedule_helpers.dart';

class FixedReminderTimePreview extends StatelessWidget {
  const FixedReminderTimePreview({
    required this.selectedTime,
    required this.selectedDays,
    required this.accentColor,
    super.key,
  });

  final TimeOfDay selectedTime;
  final Set<int> selectedDays;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final triggerAt = _nextFixedTrigger(now, selectedTime, selectedDays);
    return ReminderTimePreview(
      exactTime: AppTimeFormatter.formatTimeOfDay(
        selectedTime,
        Localizations.localeOf(context).languageCode,
      ),
      relativeText: l10n.reminderRingsIn(
        formatReminderRelativeTime(l10n, triggerAt.difference(now)),
      ),
      contextText: _triggerContext(context, now, triggerAt),
      accentColor: accentColor,
    );
  }
}

class PrayerRelativeTimePreview extends ConsumerWidget {
  const PrayerRelativeTimePreview({
    required this.mode,
    required this.anchorPrayer,
    required this.offsetMinutes,
    required this.ruleDefinition,
    required this.accentColor,
    super.key,
  });

  final ReminderMode mode;
  final String anchorPrayer;
  final int offsetMinutes;
  final String ruleDefinition;
  final Color accentColor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = AppDateUtils.addCalendarDays(today, 1);
    final dayAfterTomorrow = AppDateUtils.addCalendarDays(today, 2);
    final todayTimes = ref.watch(prayerTimesProvider(today));
    final tomorrowTimes = ref.watch(prayerTimesProvider(tomorrow));
    // Tomorrow's Isha ends at the next day's Fajr.
    final dayAfterTomorrowTimes = ref.watch(
      prayerTimesProvider(dayAfterTomorrow),
    );
    final jamaahSettings = ref.watch(jamaahSettingsProvider);
    final tokens = context.tokens;

    Widget warning(String text) => _PreviewNotice(
      icon: Icons.warning_amber_rounded,
      text: text,
      color: tokens.warningColor,
    );

    if (todayTimes.isLoading ||
        tomorrowTimes.isLoading ||
        dayAfterTomorrowTimes.isLoading) {
      return _PreviewNotice(
        icon: Icons.schedule_rounded,
        text: l10n.reminderPreviewLoading,
        color: accentColor,
      );
    }
    if (todayTimes.hasError ||
        tomorrowTimes.hasError ||
        dayAfterTomorrowTimes.hasError) {
      return warning(l10n.reminderPrayerPreviewUnavailable);
    }
    if (todayTimes.value == null || tomorrowTimes.value == null) {
      return warning(l10n.reminderPrayerLocationWarning);
    }

    final isJamaah =
        mode == ReminderMode.beforeJamaah || mode == ReminderMode.afterJamaah;
    if (isJamaah && jamaahSettings.value == null) {
      return warning(l10n.jamaahTimeNotConfigured);
    }

    final todayTrigger = _resolvePrayerTrigger(
      date: today,
      times: todayTimes.value!.times,
      tomorrowTimes: tomorrowTimes.value!.times,
      mode: mode,
      anchorPrayer: anchorPrayer,
      offsetMinutes: offsetMinutes,
      jamaahSettings: jamaahSettings.value,
    );
    final tomorrowTrigger = _resolvePrayerTrigger(
      date: tomorrow,
      times: tomorrowTimes.value!.times,
      tomorrowTimes: dayAfterTomorrowTimes.value?.times,
      mode: mode,
      anchorPrayer: anchorPrayer,
      offsetMinutes: offsetMinutes,
      jamaahSettings: jamaahSettings.value,
    );
    final triggerAt = todayTrigger != null && todayTrigger.isAfter(now)
        ? todayTrigger
        : tomorrowTrigger;
    if (triggerAt == null) {
      return warning(
        isJamaah
            ? l10n.jamaahTimeNotConfigured
            : l10n.reminderPrayerPreviewUnavailable,
      );
    }

    return ReminderTimePreview(
      ruleDefinition: ruleDefinition,
      exactTime: AppTimeFormatter.formatTimeOfDay(
        TimeOfDay.fromDateTime(triggerAt),
        Localizations.localeOf(context).languageCode,
      ),
      relativeText: l10n.reminderRingsIn(
        formatReminderRelativeTime(l10n, triggerAt.difference(now)),
      ),
      contextText: _triggerContext(context, now, triggerAt),
      accentColor: accentColor,
    );
  }
}

class ReminderTimePreview extends StatelessWidget {
  const ReminderTimePreview({
    required this.exactTime,
    required this.relativeText,
    required this.contextText,
    required this.accentColor,
    this.ruleDefinition,
    super.key,
  });

  final String? ruleDefinition;
  final String exactTime;
  final String relativeText;
  final String contextText;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: accentColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (ruleDefinition case final definition?) ...[
            Text(
              definition,
              style: textTheme.labelMedium?.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          Text(
            exactTime,
            style: textTheme.headlineSmall?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w900,
              fontFeatures: AppTypography.digitalTimeFontFeatures,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            relativeText,
            style: textTheme.bodySmall?.copyWith(
              color: accentColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            contextText,
            style: textTheme.labelSmall?.copyWith(color: tokens.textMuted),
          ),
        ],
      ),
    );
  }
}

class _PreviewNotice extends StatelessWidget {
  const _PreviewNotice({
    required this.icon,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: AppIconSizes.sm),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.tokens.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

DateTime _nextFixedTrigger(
  DateTime now,
  TimeOfDay selectedTime,
  Set<int> selectedDays,
) {
  for (var daysAhead = 0; daysAhead <= 7; daysAhead++) {
    final date = AppDateUtils.addCalendarDays(now, daysAhead);
    if (selectedDays.isNotEmpty && !selectedDays.contains(date.weekday)) {
      continue;
    }
    final triggerAt = DateTime(
      date.year,
      date.month,
      date.day,
      selectedTime.hour,
      selectedTime.minute,
    );
    if (triggerAt.isAfter(now)) return triggerAt;
  }
  return AppDateUtils.addCalendarDays(now, 1);
}

DateTime? _resolvePrayerTrigger({
  required DateTime date,
  required DailyPrayerTimes times,
  required DailyPrayerTimes? tomorrowTimes,
  required ReminderMode mode,
  required String anchorPrayer,
  required int offsetMinutes,
  required JamaahSettings? jamaahSettings,
}) {
  final TimeOfDay? baseTime;
  var baseDate = date;
  var baseTimezone = times.timezone;
  if (mode == ReminderMode.beforeJamaah || mode == ReminderMode.afterJamaah) {
    baseTime = jamaahSettings?.getEffectiveTime(date, anchorPrayer);
  } else if (mode == ReminderMode.beforePrayerEnd) {
    final prayerEnd = resolvePrayerEndAnchor(
      prayerName: anchorPrayer,
      prayerDate: date,
      prayerTimes: times,
      nextDayPrayerTimes: tomorrowTimes,
    );
    baseTime = prayerEnd?.time;
    if (prayerEnd != null) {
      baseDate = prayerEnd.date;
      if (!AppDateUtils.isSameDate(baseDate, date) && tomorrowTimes != null) {
        baseTimezone = tomorrowTimes.timezone;
      }
    }
  } else {
    baseTime = switch (anchorPrayer) {
      'fajr' => times.fajr,
      'sunrise' => times.sunrise,
      'dhuhr' => times.dhuhr,
      'asr' => times.asr,
      'maghrib' => times.maghrib,
      'isha' => times.isha,
      _ => null,
    };
  }
  if (baseTime == null) return null;
  final before =
      mode == ReminderMode.beforePrayerStart ||
      mode == ReminderMode.beforePrayerEnd ||
      mode == ReminderMode.beforeJamaah;
  return prayerWallClockDateTime(
    date: baseDate,
    time: baseTime,
    timezone: baseTimezone,
    offsetMinutes: before ? -offsetMinutes : offsetMinutes,
  );
}

String _triggerContext(BuildContext context, DateTime now, DateTime triggerAt) {
  final l10n = AppLocalizations.of(context);
  if (_sameDay(now, triggerAt)) return l10n.today;
  if (_sameDay(AppDateUtils.addCalendarDays(now, 1), triggerAt)) {
    return l10n.reminderPreviewTomorrow;
  }
  return reminderWeekdayLabel(context, triggerAt.weekday);
}

bool _sameDay(DateTime first, DateTime second) {
  return first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}
