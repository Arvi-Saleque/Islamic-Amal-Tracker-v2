import 'package:flutter/material.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/app_time_formatter.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../data/reminder_presets.dart';
import '../../data/reminder_repository.dart';
import '../../data/today_reminder_occurrences.dart';
import '../controllers/reminder_form_controller.dart';
import '../models/reminder_form_state.dart';
import '../models/reminder_mode.dart';

String formatReminderDeliveryLabel(
  AppLocalizations l10n,
  DeliveryMode deliveryMode,
) {
  // Keep the persisted gentle_beep value for compatibility. Gentle reminders
  // now use the device/default notification sound.
  return switch (deliveryMode) {
    DeliveryMode.silentNotification => l10n.reminderDeliverySilentTitle,
    DeliveryMode.gentleBeep => l10n.reminderDeliveryGentleTitle,
    DeliveryMode.silentFullScreen => l10n.reminderDeliveryFullScreenLabel(
      l10n.reminderDeliverySilentTitle,
    ),
    DeliveryMode.gentleFullScreen => l10n.reminderDeliveryFullScreenLabel(
      l10n.reminderDeliveryGentleTitle,
    ),
    DeliveryMode.strongAlarm => l10n.reminderDeliveryStrongTitle,
  };
}

String formatReminderDeliveryLabelFromValue(
  AppLocalizations l10n,
  String value,
) {
  final deliveryMode = deliveryModeFromValue(value);
  return formatReminderDeliveryLabel(l10n, deliveryMode);
}

String formatPresetScheduleSummary(
  BuildContext context, {
  required ReminderScheduleType scheduleType,
  String? prayerAnchor,
  int? offsetMinutes,
  int? defaultHour,
  int? defaultMinute,
}) {
  final l10n = AppLocalizations.of(context);
  final offset = offsetMinutes ?? 0;

  if (scheduleType == ReminderScheduleType.beforePrayer) {
    final prayer = reminderPrayerChipLabel(context, prayerAnchor ?? 'fajr');
    return l10n.minutesBeforeLabel(
      AppTimeFormatter.localizeDigits(
        AppTimeFormatter.localizeDigits(offset.toString(), l10n.localeName),
        l10n.localeName,
      ),
      l10n.beforeWord,
      prayer,
    );
  }
  if (scheduleType == ReminderScheduleType.afterPrayer) {
    final prayer = reminderPrayerChipLabel(context, prayerAnchor ?? 'fajr');
    return l10n.minutesAfterLabel(
      AppTimeFormatter.localizeDigits(
        AppTimeFormatter.localizeDigits(offset.toString(), l10n.localeName),
        l10n.localeName,
      ),
      l10n.afterWord,
      prayer,
    );
  }
  final hour = defaultHour ?? 9;
  final minute = defaultMinute ?? 0;
  return AppTimeFormatter.formatTimeOfDay(
    TimeOfDay(hour: hour, minute: minute),
    Localizations.localeOf(context).languageCode,
  );
}

String formatPresetScheduleSummaryFromPreset(
  BuildContext context,
  ReminderPreset preset,
) {
  return formatPresetScheduleSummary(
    context,
    scheduleType: preset.scheduleType,
    prayerAnchor: preset.prayerAnchor,
    offsetMinutes: preset.offsetMinutes,
    defaultHour: preset.defaultHour,
    defaultMinute: preset.defaultMinute,
  );
}

List<int> getRuleDaysOfWeek(ReminderRule rule) {
  final daysStr = rule.repeatDays ?? rule.daysOfWeek;
  return decodeReminderDaysOfWeek(daysStr);
}

bool isReminderScheduledForToday(ReminderRule rule) {
  final today = DateTime.now().weekday;
  final days = getRuleDaysOfWeek(rule);
  return days.isEmpty || days.contains(today);
}

String formatReminderScheduleTime(BuildContext context, ReminderRule rule) {
  final l10n = AppLocalizations.of(context);
  final type = rule.scheduleType;

  final isBefore =
      type == ReminderScheduleType.beforePrayer.value ||
      type == ReminderScheduleType.beforePrayerStart.value ||
      type == ReminderScheduleType.beforePrayerEnd.value ||
      type == ReminderScheduleType.beforeJamaah.value ||
      type == 'before_prayer' ||
      type == 'before_prayer_start' ||
      type == 'before_prayer_end' ||
      type == 'before_jamaah';

  final isAfter =
      type == ReminderScheduleType.afterPrayer.value ||
      type == ReminderScheduleType.afterPrayerStart.value ||
      type == ReminderScheduleType.afterJamaah.value ||
      type == 'after_prayer' ||
      type == 'after_prayer_start' ||
      type == 'after_jamaah';

  final anchor = rule.anchorPrayer ?? rule.prayerName;
  final offset = rule.anchorOffset ?? rule.offsetMinutes ?? 0;

  if (isBefore || isAfter) {
    if (anchor == null) return '';
    final prayer = reminderPrayerChipLabel(context, anchor);
    final scheduleLabel = switch (type) {
      'before_prayer' ||
      'before_prayer_start' ||
      'beforePrayer' ||
      'beforePrayerStart' => l10n.beforeStartLabel,
      'after_prayer' ||
      'after_prayer_start' ||
      'afterPrayer' ||
      'afterPrayerStart' => l10n.afterStartLabel,
      'before_prayer_end' || 'beforePrayerEnd' => l10n.beforeEndLabel,
      'before_jamaah' || 'beforeJamaah' => l10n.beforeJamaahLabel,
      'after_jamaah' || 'afterJamaah' => l10n.afterJamaahLabel,
      _ => isBefore ? l10n.beforeWord : l10n.afterWord,
    };
    return isBefore
        ? l10n.minutesBeforeLabel(
            AppTimeFormatter.localizeDigits(
              AppTimeFormatter.localizeDigits(
                offset.toString(),
                l10n.localeName,
              ),
              l10n.localeName,
            ),
            scheduleLabel,
            prayer,
          )
        : l10n.minutesAfterLabel(
            AppTimeFormatter.localizeDigits(
              AppTimeFormatter.localizeDigits(
                offset.toString(),
                l10n.localeName,
              ),
              l10n.localeName,
            ),
            scheduleLabel,
            prayer,
          );
  }

  // Fixed time
  int? hr = rule.hour;
  int? min = rule.minute;
  if (hr == null && rule.fixedTimeMinutes != null) {
    hr = rule.fixedTimeMinutes! ~/ 60;
    min = rule.fixedTimeMinutes! % 60;
  }
  if (hr == null || min == null) return '';
  return AppTimeFormatter.formatTimeOfDay(
    TimeOfDay(hour: hr, minute: min),
    Localizations.localeOf(context).languageCode,
  );
}

String formatReminderRepeatSummary(BuildContext context, ReminderRule rule) {
  final l10n = AppLocalizations.of(context);
  final days = getRuleDaysOfWeek(rule);
  if (days.isEmpty || days.length == 7) {
    return l10n.everyDay;
  }
  return days.map((day) => reminderWeekdayLabel(context, day)).join(', ');
}

String formatReminderFixedScheduleSummary(
  BuildContext context,
  ReminderRule rule,
) {
  final l10n = AppLocalizations.of(context);
  final time = formatReminderScheduleTime(context, rule);
  if (time.isEmpty) return formatReminderRepeatSummary(context, rule);

  final repeat = formatReminderRepeatSummary(context, rule);
  final todayLabel = isReminderScheduledForToday(rule)
      ? l10n.scheduledToday
      : null;

  if (todayLabel != null && repeat == l10n.everyDay) {
    return '$todayLabel • $time';
  }
  return '$time • $repeat';
}

String formatReminderFullScheduleSummary(
  BuildContext context,
  ReminderRule rule,
) {
  final type = rule.scheduleType;
  final isRelative =
      type == ReminderScheduleType.beforePrayer.value ||
      type == ReminderScheduleType.afterPrayer.value ||
      type == ReminderScheduleType.beforePrayerStart.value ||
      type == ReminderScheduleType.afterPrayerStart.value ||
      type == ReminderScheduleType.beforePrayerEnd.value ||
      type == ReminderScheduleType.beforeJamaah.value ||
      type == ReminderScheduleType.afterJamaah.value ||
      type == 'before_prayer' ||
      type == 'after_prayer' ||
      type == 'before_prayer_start' ||
      type == 'after_prayer_start' ||
      type == 'before_prayer_end' ||
      type == 'before_jamaah' ||
      type == 'after_jamaah';

  if (isRelative) {
    return formatReminderScheduleTime(context, rule);
  }
  return formatReminderFixedScheduleSummary(context, rule);
}

String formatReminderRuleDefinitionSummary(
  BuildContext context,
  ReminderRule rule,
) {
  final l10n = AppLocalizations.of(context);
  if (isPrayerRelativeReminderRule(rule)) {
    return formatReminderScheduleTime(context, rule);
  }
  return isWeeklyReminder(rule)
      ? l10n.reminderRuleWeekly
      : l10n.reminderRuleDaily;
}

String formatReminderRelativeTime(
  AppLocalizations l10n,
  Duration remaining, {
  bool past = false,
}) {
  final duration = remaining.abs();
  final totalMinutes = duration.inMinutes;
  if (totalMinutes < 1) return l10n.reminderTimeNow;
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  final value = switch ((hours, minutes)) {
    (0, final minutes) => l10n.reminderTimeMinutes(minutes),
    (final hours, 0) => l10n.reminderTimeHours(hours),
    (final hours, final minutes) => l10n.reminderTimeHoursMinutes(
      hours,
      minutes,
    ),
  };
  final localizedValue = AppTimeFormatter.localizeDigits(
    value,
    l10n.localeName,
  );
  return past
      ? l10n.reminderTimeTriggeredAgo(localizedValue)
      : l10n.reminderTimeIn(localizedValue);
}

String formatTodayReminderStatus(
  AppLocalizations l10n,
  TodayReminderStatus status,
) {
  return switch (status) {
    TodayReminderStatus.upcoming => l10n.reminderStatusUpcoming,
    TodayReminderStatus.triggered => l10n.reminderStatusTriggered,
    TodayReminderStatus.missed => l10n.reminderStatusMissed,
    TodayReminderStatus.dismissed => l10n.reminderStatusDismissed,
    TodayReminderStatus.snoozed => l10n.reminderStatusSnoozed,
    TodayReminderStatus.completed => l10n.reminderStatusCompleted,
  };
}

ReminderTargetType reminderTargetTypeFor(ReminderRule rule) {
  return ReminderTargetType.values.firstWhere(
    (e) => e.value == rule.targetType,
    orElse: () => ReminderTargetType.trackerItem,
  );
}

bool isPrayerLinkedReminder(ReminderRule rule) {
  final type = rule.scheduleType;
  return type == ReminderScheduleType.beforePrayer.value ||
      type == ReminderScheduleType.afterPrayer.value ||
      type == ReminderScheduleType.beforePrayerStart.value ||
      type == ReminderScheduleType.afterPrayerStart.value ||
      type == ReminderScheduleType.beforePrayerEnd.value ||
      type == ReminderScheduleType.beforeJamaah.value ||
      type == ReminderScheduleType.afterJamaah.value ||
      type == 'before_prayer' ||
      type == 'after_prayer' ||
      type == 'before_prayer_start' ||
      type == 'after_prayer_start' ||
      type == 'before_prayer_end' ||
      type == 'before_jamaah' ||
      type == 'after_jamaah' ||
      rule.targetType == ReminderTargetType.prayer.value;
}

bool isCustomOrPersonalReminder(ReminderRule rule) {
  return rule.targetType == ReminderTargetType.custom.value;
}

bool isWeeklyReminder(ReminderRule rule) {
  final st = rule.scheduleType;
  final isFixed =
      st == ReminderScheduleType.fixedTime.value || st == 'fixed_time';
  if (!isFixed) return false;
  final days = decodeReminderDaysOfWeek(rule.repeatDays ?? rule.daysOfWeek);
  return days.isNotEmpty && days.length < 7;
}

bool isDailyReminder(ReminderRule rule) {
  final st = rule.scheduleType;
  final isFixed =
      st == ReminderScheduleType.fixedTime.value || st == 'fixed_time';
  if (!isFixed) return false;
  final days = decodeReminderDaysOfWeek(rule.repeatDays ?? rule.daysOfWeek);
  return days.isEmpty || days.length == 7;
}

String getLocalizedCoreReminderTitle(
  BuildContext context,
  String? titleKey,
  String fallbackTitle,
) {
  return getLocalizedReminderTitle(context, titleKey, fallbackTitle);
}

String getLocalizedReminderTitle(
  BuildContext context,
  String? titleKey,
  String fallbackTitle,
) {
  final l10n = AppLocalizations.of(context);
  if (titleKey == null) return fallbackTitle;
  return switch (titleKey) {
    'core_reminder_fajr' || 'corePrayerFajr' => l10n.core_reminder_fajr,
    'core_reminder_dhuhr' || 'corePrayerDhuhr' => l10n.core_reminder_dhuhr,
    'core_reminder_asr' || 'corePrayerAsr' => l10n.core_reminder_asr,
    'core_reminder_maghrib' ||
    'corePrayerMaghrib' => l10n.core_reminder_maghrib,
    'core_reminder_isha' || 'corePrayerIsha' => l10n.core_reminder_isha,
    'core_reminder_morning_azkar' ||
    'coreAzkarMorning' => l10n.core_reminder_morning_azkar,
    'core_reminder_evening_azkar' ||
    'coreAzkarEvening' => l10n.core_reminder_evening_azkar,
    'core_reminder_night_amal' ||
    'coreNightAmal' => l10n.core_reminder_night_amal,
    'tahajjudWakeupPreset' => l10n.tahajjudWakeupPreset,
    'suhurReminderPreset' => l10n.suhurReminderPreset,
    'surahKahfFridayPreset' => l10n.surahKahfFridayPreset,
    'jumuahPrepPreset' => l10n.jumuahPrepPreset,
    'sleepReminderFajrPreset' => l10n.sleepReminderFajrPreset,
    'streakProtectionPreset' => l10n.streakProtectionPreset,
    'presetSurahYasin' => l10n.presetSurahYasin,
    'presetSurahWaqiah' => l10n.presetSurahWaqiah,
    'presetReadSurahMulk' => l10n.presetReadSurahMulk,
    _ => fallbackTitle,
  };
}

String? getLocalizedReminderNote(
  BuildContext context,
  String? noteKey,
  String? fallbackNote,
) {
  final l10n = AppLocalizations.of(context);
  if (noteKey == null) return fallbackNote;
  return switch (noteKey) {
    'tahajjudWakeupPresetNote' => l10n.tahajjudWakeupPresetNote,
    'suhurReminderPresetNote' => l10n.suhurReminderPresetNote,
    'surahKahfFridayPresetNote' => l10n.surahKahfFridayPresetNote,
    'jumuahPrepPresetNote' => l10n.jumuahPrepPresetNote,
    'sleepReminderFajrPresetNote' => l10n.sleepReminderFajrPresetNote,
    'streakProtectionPresetNote' => l10n.streakProtectionPresetNote,
    _ => fallbackNote,
  };
}

String getLocalizedReminderSubtitle(
  BuildContext context,
  String? subtitleKey,
  String fallbackSubtitle,
) {
  final l10n = AppLocalizations.of(context);
  if (subtitleKey == null) return fallbackSubtitle;
  return switch (subtitleKey) {
    'tahajjudWakeupPresetSubtitle' => l10n.tahajjudWakeupPresetSubtitle,
    'suhurReminderPresetSubtitle' => l10n.suhurReminderPresetSubtitle,
    'surahKahfFridayPresetSubtitle' => l10n.surahKahfFridayPresetSubtitle,
    'jumuahPrepPresetSubtitle' => l10n.jumuahPrepPresetSubtitle,
    'sleepReminderFajrPresetSubtitle' => l10n.sleepReminderFajrPresetSubtitle,
    'streakProtectionPresetSubtitle' => l10n.streakProtectionPresetSubtitle,
    _ => fallbackSubtitle,
  };
}

String shortWeekdayLabel(BuildContext context, int weekday) {
  final l10n = AppLocalizations.of(context);
  return switch (weekday) {
    DateTime.monday => l10n.shortMon,
    DateTime.tuesday => l10n.shortTue,
    DateTime.wednesday => l10n.shortWed,
    DateTime.thursday => l10n.shortThu,
    DateTime.friday => l10n.shortFri,
    DateTime.saturday => l10n.shortSat,
    DateTime.sunday => l10n.shortSun,
    _ => '',
  };
}

String formatFormScheduleSummary(BuildContext context, ReminderFormState form) {
  final l10n = AppLocalizations.of(context);
  if (form.mode != ReminderMode.fixedTime) {
    final prayer = reminderPrayerChipLabel(context, form.anchorPrayer);
    final isBefore =
        form.mode == ReminderMode.beforePrayerStart ||
        form.mode == ReminderMode.beforePrayerEnd ||
        form.mode == ReminderMode.beforeJamaah;
    final scheduleLabel = switch (form.mode) {
      ReminderMode.beforePrayerStart => l10n.beforeStartLabel,
      ReminderMode.afterPrayerStart => l10n.afterStartLabel,
      ReminderMode.beforePrayerEnd => l10n.beforeEndLabel,
      ReminderMode.beforeJamaah => l10n.beforeJamaahLabel,
      ReminderMode.afterJamaah => l10n.afterJamaahLabel,
      _ => isBefore ? l10n.beforeWord : l10n.afterWord,
    };
    return isBefore
        ? l10n.minutesBeforeLabel(
            AppTimeFormatter.localizeDigits(
              form.offsetMinutes.toString(),
              l10n.localeName,
            ),
            scheduleLabel,
            prayer,
          )
        : l10n.minutesAfterLabel(
            AppTimeFormatter.localizeDigits(
              form.offsetMinutes.toString(),
              l10n.localeName,
            ),
            scheduleLabel,
            prayer,
          );
  } else {
    final time = AppTimeFormatter.formatTimeOfDay(
      form.selectedTime,
      Localizations.localeOf(context).languageCode,
    );
    final days = form.selectedDays.toList(growable: false);
    if (days.isEmpty || days.length == 7) {
      return '$time • ${l10n.everyDay}';
    }
    final repeatStr = days
        .map((day) => reminderWeekdayLabel(context, day))
        .join(', ');
    return '$time • $repeatStr';
  }
}
