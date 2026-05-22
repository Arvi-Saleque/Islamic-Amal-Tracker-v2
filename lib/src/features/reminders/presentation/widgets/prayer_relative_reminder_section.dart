import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../prayer/data/prayer_time_models.dart';
import '../../../prayer/data/prayer_time_service.dart';
import '../controllers/reminder_form_controller.dart';
import '../models/reminder_mode.dart';
import 'reminder_prayer_offset_controls.dart';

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

    final previewTime = todayTimes.whenOrNull(
      data: (result) => result == null
          ? null
          : _computePreviewTime(
              context,
              result.times,
              anchorPrayer,
              offsetMinutes,
              mode,
            ),
    );
    final timesLoaded = todayTimes.hasValue;
    final noLocation = timesLoaded && todayTimes.value == null;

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
        ],
      ],
    );
  }
}

String? _computePreviewTime(
  BuildContext context,
  DailyPrayerTimes times,
  String anchorPrayer,
  int offsetMinutes,
  ReminderMode mode,
) {
  final prayerTime = switch (anchorPrayer) {
    'fajr' => times.fajr,
    'dhuhr' => times.dhuhr,
    'asr' => times.asr,
    'maghrib' => times.maghrib,
    'isha' => times.isha,
    _ => null,
  };
  if (prayerTime == null) return null;

  final delta = mode == ReminderMode.beforePrayer
      ? -offsetMinutes
      : offsetMinutes;
  int totalMinutes = prayerTime.hour * 60 + prayerTime.minute + delta;
  totalMinutes = ((totalMinutes % 1440) + 1440) % 1440;
  final tod = TimeOfDay(hour: totalMinutes ~/ 60, minute: totalMinutes % 60);
  return tod.format(context);
}
