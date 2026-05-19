import 'package:flutter/material.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../data/reminder_presets.dart';
import '../../data/reminder_repository.dart';
import '../controllers/reminder_form_controller.dart';

String formatPresetScheduleSummary(
  BuildContext context, {
  required ReminderScheduleType scheduleType,
  String? prayerAnchor,
  int? offsetMinutes,
  int? defaultHour,
  int? defaultMinute,
}) {
  final l10n = AppLocalizations.of(context);
  final isBn = l10n.localeName.startsWith('bn');
  final offset = offsetMinutes ?? 0;

  if (scheduleType == ReminderScheduleType.beforePrayer) {
    final prayer = reminderPrayerChipLabel(context, prayerAnchor ?? 'fajr');
    return isBn ? '$offset মি. $prayer-এর আগে' : '$offset min before $prayer';
  }
  if (scheduleType == ReminderScheduleType.afterPrayer) {
    final prayer = reminderPrayerChipLabel(context, prayerAnchor ?? 'fajr');
    return isBn ? '$offset মি. $prayer-এর পর' : '$offset min after $prayer';
  }
  final hour = defaultHour ?? 9;
  final minute = defaultMinute ?? 0;
  return TimeOfDay(hour: hour, minute: minute).format(context);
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

bool isReminderScheduledForToday(ReminderRule rule) {
  final today = DateTime.now().weekday;
  return rule.daysOfWeek == null ||
      rule.daysOfWeek!.isEmpty ||
      decodeReminderDaysOfWeek(rule.daysOfWeek).contains(today);
}

String formatReminderScheduleTime(BuildContext context, ReminderRule rule) {
  final l10n = AppLocalizations.of(context);
  final isBn = l10n.localeName.startsWith('bn');

  if (rule.scheduleType == ReminderScheduleType.beforePrayer.value) {
    if (rule.anchorPrayer == null) return '';
    final prayer = reminderPrayerChipLabel(context, rule.anchorPrayer!);
    final offset = rule.anchorOffset ?? 0;
    return isBn ? '$offset মি. $prayer-এর আগে' : '$offset min before $prayer';
  }

  if (rule.scheduleType == ReminderScheduleType.afterPrayer.value) {
    if (rule.anchorPrayer == null) return '';
    final prayer = reminderPrayerChipLabel(context, rule.anchorPrayer!);
    final offset = rule.anchorOffset ?? 0;
    return isBn ? '$offset মি. $prayer-এর পর' : '$offset min after $prayer';
  }

  if (rule.hour == null || rule.minute == null) return '';
  return TimeOfDay(hour: rule.hour!, minute: rule.minute!).format(context);
}

String formatReminderRepeatSummary(BuildContext context, ReminderRule rule) {
  final l10n = AppLocalizations.of(context);
  final days = decodeReminderDaysOfWeek(rule.daysOfWeek);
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
  if (rule.scheduleType == ReminderScheduleType.beforePrayer.value ||
      rule.scheduleType == ReminderScheduleType.afterPrayer.value) {
    return formatReminderScheduleTime(context, rule);
  }
  return formatReminderFixedScheduleSummary(context, rule);
}

ReminderTargetType reminderTargetTypeFor(ReminderRule rule) {
  return ReminderTargetType.values.firstWhere(
    (e) => e.value == rule.targetType,
    orElse: () => ReminderTargetType.trackerItem,
  );
}

bool isPrayerLinkedReminder(ReminderRule rule) {
  return rule.scheduleType == ReminderScheduleType.beforePrayer.value ||
      rule.scheduleType == ReminderScheduleType.afterPrayer.value ||
      rule.targetType == ReminderTargetType.prayer.value;
}

bool isCustomOrPersonalReminder(ReminderRule rule) {
  return rule.targetType == ReminderTargetType.custom.value;
}
