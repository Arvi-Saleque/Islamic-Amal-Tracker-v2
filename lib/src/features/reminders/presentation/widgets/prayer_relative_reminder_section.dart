import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_date_utils.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../prayer/data/prayer_time_anchor.dart';
import '../../../prayer/data/prayer_time_models.dart';
import '../../../prayer/data/prayer_time_service.dart';
import '../../../prayer/data/jamaah_settings_repository.dart';
import '../../../prayer/presentation/jamaah_times_screen.dart';
import '../controllers/reminder_form_controller.dart';
import '../models/reminder_mode.dart';
import 'reminder_prayer_offset_controls.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/app_time_formatter.dart';

class PrayerRelativeReminderSection extends ConsumerWidget {
  const PrayerRelativeReminderSection({
    required this.prayerKeys,
    required this.anchorPrayer,
    required this.offsetMinutes,
    required this.mode,
    required this.accentColor,
    required this.onAnchorChanged,
    required this.onOffsetChanged,
    super.key,
  });

  final List<String> prayerKeys;
  final String anchorPrayer;
  final int offsetMinutes;
  final ReminderMode mode;
  final Color accentColor;
  final ValueChanged<String> onAnchorChanged;
  final ValueChanged<int> onOffsetChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final today = DateTime.now();
    final todayKey = DateTime(today.year, today.month, today.day);
    final todayTimes = ref.watch(prayerTimesProvider(todayKey));

    final tomorrow = AppDateUtils.addCalendarDays(today, 1);
    final tomorrowKey = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
    final tomorrowTimes = ref.watch(prayerTimesProvider(tomorrowKey));

    final jamaahSettingsAsync = ref.watch(jamaahSettingsProvider);

    final previewTime = todayTimes.whenOrNull(
      data: (result) => result == null
          ? null
          : _computePreviewTime(
              context,
              result.times,
              tomorrowTimes.value?.times,
              anchorPrayer,
              offsetMinutes,
              mode,
              jamaahSettingsAsync.value,
            ),
    );
    final timesLoaded = todayTimes.hasValue;
    final noLocation = timesLoaded && todayTimes.value == null;

    final isJamaahMode =
        mode == ReminderMode.beforeJamaah || mode == ReminderMode.afterJamaah;
    final jamaahTimeMissing =
        isJamaahMode &&
        (jamaahSettingsAsync.value == null ||
            jamaahSettingsAsync.value!.getEffectiveTime(today, anchorPrayer) ==
                null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.prayerAnchor,
          style: textTheme.titleSmall?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final key in prayerKeys)
              PremiumCategoryChip(
                label: reminderPrayerChipLabel(context, key),
                selected: anchorPrayer == key,
                accent: accentColor,
                onSelected: (_) => onAnchorChanged(key),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        ReminderPrayerOffsetControls(
          offsetMinutes: offsetMinutes,
          accentColor: accentColor,
          onOffsetChanged: onOffsetChanged,
        ),
        if (previewTime != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.reminderPreviewTime(previewTime),
            style: textTheme.bodySmall?.copyWith(
              color: accentColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ] else if (noLocation) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.reminderNoLocationPreview,
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ] else if (jamaahTimeMissing) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.jamaahTimeNotConfigured,
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          // There was no way to set it from here (or anywhere) before.
          const JamaahTimesLink(),
        ],
      ],
    );
  }
}

String? _computePreviewTime(
  BuildContext context,
  DailyPrayerTimes times,
  DailyPrayerTimes? tomorrowTimes,
  String anchorPrayer,
  int offsetMinutes,
  ReminderMode mode,
  JamaahSettings? jamaahSettings,
) {
  TimeOfDay? baseTime;

  final isJamaah =
      mode == ReminderMode.beforeJamaah || mode == ReminderMode.afterJamaah;

  if (isJamaah) {
    if (jamaahSettings == null) return null;
    baseTime = jamaahSettings.getEffectiveTime(DateTime.now(), anchorPrayer);
  } else if (mode == ReminderMode.beforePrayerEnd) {
    baseTime = resolvePrayerEndAnchor(
      prayerName: anchorPrayer,
      prayerDate: DateTime.now(),
      prayerTimes: times,
      nextDayPrayerTimes: tomorrowTimes,
    )?.time;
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

  final isBefore =
      mode == ReminderMode.beforePrayerStart ||
      mode == ReminderMode.beforePrayerEnd ||
      mode == ReminderMode.beforeJamaah;

  final delta = isBefore ? -offsetMinutes : offsetMinutes;
  int totalMinutes = baseTime.hour * 60 + baseTime.minute + delta;
  totalMinutes = ((totalMinutes % 1440) + 1440) % 1440;
  final tod = TimeOfDay(hour: totalMinutes ~/ 60, minute: totalMinutes % 60);
  return AppTimeFormatter.formatTimeOfDay(
    tod,
    Localizations.localeOf(context).languageCode,
  );
}
