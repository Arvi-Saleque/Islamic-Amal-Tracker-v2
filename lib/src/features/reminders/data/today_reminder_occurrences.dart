import 'package:flutter/material.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../prayer/data/jamaah_settings_repository.dart';
import '../../prayer/data/prayer_time_anchor.dart';
import '../../prayer/data/prayer_time_models.dart';
import '../../prayer/data/prayer_time_zone.dart';
import '../../smart/data/smart_event_types.dart';
import 'reminder_repository.dart';
import 'reminder_occurrence_metadata.dart';

enum TodayReminderStatus {
  upcoming,
  triggered,
  missed,
  dismissed,
  snoozed,
  completed,
}

class TodayReminderOccurrence {
  const TodayReminderOccurrence({
    required this.rule,
    required this.occurrenceId,
    required this.triggerAt,
    required this.deliveryMode,
    required this.status,
    required this.remaining,
  });

  final ReminderRule rule;
  final String occurrenceId;
  final DateTime triggerAt;
  final DeliveryMode deliveryMode;
  final TodayReminderStatus status;
  final Duration remaining;
}

class TodayReminderOccurrencesResult {
  const TodayReminderOccurrencesResult({
    required this.upcoming,
    required this.earlier,
    required this.hasUnresolvedPrayerRelativeReminders,
  });

  final List<TodayReminderOccurrence> upcoming;
  final List<TodayReminderOccurrence> earlier;
  final bool hasUnresolvedPrayerRelativeReminders;
}

String todayReminderOccurrenceId(String ruleId, DateTime triggerAt) {
  return reminderOccurrenceId(ruleId, triggerAt);
}

TodayReminderOccurrencesResult resolveTodayReminderOccurrences({
  required List<ReminderRule> rules,
  required List<SmartReminderEvent> events,
  required DateTime now,
  required bool hasPrayerLocation,
  required DailyPrayerTimes? yesterdayPrayerTimes,
  required DailyPrayerTimes? todayPrayerTimes,
  required DailyPrayerTimes? tomorrowPrayerTimes,
  required JamaahSettings? jamaahSettings,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = DateTime(today.year, today.month, today.day - 1);
  final tomorrow = AppDateUtils.addCalendarDays(today, 1);
  final eventsByOccurrence = <String, SmartReminderEvent>{};
  for (final event in events) {
    final ruleId = event.reminderRuleId;
    if (ruleId == null) continue;
    final id = todayReminderOccurrenceId(ruleId, event.scheduledFor);
    eventsByOccurrence[id] = event;
  }

  final upcoming = <TodayReminderOccurrence>[];
  final earlier = <TodayReminderOccurrence>[];
  var hasUnresolvedPrayerRelativeReminders = false;

  for (final rule in rules) {
    if (!rule.isEnabled || rule.deletedAt != null) continue;
    final isPrayerRelative = isPrayerRelativeReminderRule(rule);
    final usesPreviousIsha = _isIshaPrayerEndRule(rule);
    final triggerAt = calculateReminderOccurrenceForDate(
      rule: rule,
      date: usesPreviousIsha ? yesterday : today,
      hasPrayerLocation: hasPrayerLocation,
      prayerTimes: usesPreviousIsha ? yesterdayPrayerTimes : todayPrayerTimes,
      tomorrowPrayerTimes: usesPreviousIsha
          ? todayPrayerTimes
          : tomorrowPrayerTimes,
      jamaahSettings: jamaahSettings,
    );
    if (triggerAt == null) {
      if (isPrayerRelative) {
        hasUnresolvedPrayerRelativeReminders = true;
      }
      continue;
    }
    if (triggerAt.isBefore(today) || !triggerAt.isBefore(tomorrow)) continue;

    final occurrenceId = todayReminderOccurrenceId(rule.id, triggerAt);
    final event = eventsByOccurrence[occurrenceId];
    final status = _statusFor(event: event, triggerAt: triggerAt, now: now);
    final occurrence = TodayReminderOccurrence(
      rule: rule,
      occurrenceId: occurrenceId,
      triggerAt: triggerAt,
      deliveryMode: _deliveryModeFor(rule.deliveryMode),
      status: status,
      remaining: triggerAt.difference(now),
    );
    if (status == TodayReminderStatus.upcoming) {
      upcoming.add(occurrence);
    } else {
      earlier.add(occurrence);
    }
  }

  upcoming.sort((a, b) => a.triggerAt.compareTo(b.triggerAt));
  earlier.sort((a, b) => b.triggerAt.compareTo(a.triggerAt));
  return TodayReminderOccurrencesResult(
    upcoming: upcoming,
    earlier: earlier,
    hasUnresolvedPrayerRelativeReminders: hasUnresolvedPrayerRelativeReminders,
  );
}

DateTime? calculateReminderOccurrenceForDate({
  required ReminderRule rule,
  required DateTime date,
  required bool hasPrayerLocation,
  required DailyPrayerTimes? prayerTimes,
  required DailyPrayerTimes? tomorrowPrayerTimes,
  required JamaahSettings? jamaahSettings,
}) {
  final dateOnly = DateTime(date.year, date.month, date.day);
  if (_isFixedTimeRule(rule)) {
    final days = decodeReminderDaysOfWeek(rule.repeatDays ?? rule.daysOfWeek);
    if (days.isNotEmpty && !days.contains(dateOnly.weekday)) return null;
    final hour = rule.hour ?? _hourFromMinutes(rule.fixedTimeMinutes);
    final minute = rule.minute ?? _minuteFromMinutes(rule.fixedTimeMinutes);
    if (hour == null || minute == null) return null;
    return DateTime(dateOnly.year, dateOnly.month, dateOnly.day, hour, minute);
  }

  if (!isPrayerRelativeReminderRule(rule) ||
      !hasPrayerLocation ||
      prayerTimes == null) {
    return null;
  }

  final anchor = rule.prayerName ?? rule.anchorPrayer;
  if (anchor == null) return null;
  final type = rule.scheduleType;
  final isJamaah = _isJamaahRule(type);
  final isPrayerEnd =
      type == ReminderScheduleType.beforePrayerEnd.value ||
      type == 'before_prayer_end';
  final prayerEnd = isPrayerEnd
      ? resolvePrayerEndAnchor(
          prayerName: anchor,
          prayerDate: dateOnly,
          prayerTimes: prayerTimes,
          nextDayPrayerTimes: tomorrowPrayerTimes,
        )
      : null;
  final baseTime = isJamaah
      ? jamaahSettings?.getEffectiveTime(dateOnly, anchor)
      : isPrayerEnd
      ? prayerEnd?.time
      : _prayerTimeFor(anchor, prayerTimes);
  if (baseTime == null) return null;

  final baseDate = prayerEnd?.date ?? dateOnly;
  final baseTimezone =
      prayerEnd != null &&
          !AppDateUtils.isSameDate(baseDate, dateOnly) &&
          tomorrowPrayerTimes != null
      ? tomorrowPrayerTimes.timezone
      : prayerTimes.timezone;

  final offset = rule.offsetMinutes ?? rule.anchorOffset ?? 0;
  final delta = _isBeforeRule(type) ? -offset : offset;
  return prayerWallClockDateTime(
    date: baseDate,
    time: baseTime,
    timezone: baseTimezone,
    offsetMinutes: delta,
  );
}

bool isPrayerRelativeReminderRule(ReminderRule rule) {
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
      type == 'after_jamaah';
}

TodayReminderStatus _statusFor({
  required SmartReminderEvent? event,
  required DateTime triggerAt,
  required DateTime now,
}) {
  if (event?.completedAfterAt != null ||
      event?.actionTaken == SmartReminderActionTaken.completed.value) {
    return TodayReminderStatus.completed;
  }
  if (event?.dismissedAt != null ||
      event?.actionTaken == SmartReminderActionTaken.dismissed.value) {
    return TodayReminderStatus.dismissed;
  }
  if (event?.snoozedAt != null ||
      event?.actionTaken == SmartReminderActionTaken.snoozed.value) {
    return TodayReminderStatus.snoozed;
  }
  if (event?.firedAt != null || event?.openedAt != null) {
    return TodayReminderStatus.triggered;
  }
  return triggerAt.isAfter(now)
      ? TodayReminderStatus.upcoming
      : TodayReminderStatus.missed;
}

DeliveryMode _deliveryModeFor(String value) {
  return DeliveryMode.values.firstWhere(
    (mode) => mode.value == value,
    orElse: () => DeliveryMode.gentleBeep,
  );
}

bool _isFixedTimeRule(ReminderRule rule) {
  return rule.scheduleType == ReminderScheduleType.fixedTime.value ||
      rule.scheduleType == 'fixed_time';
}

bool _isBeforeRule(String type) {
  return type == ReminderScheduleType.beforePrayer.value ||
      type == ReminderScheduleType.beforePrayerStart.value ||
      type == ReminderScheduleType.beforePrayerEnd.value ||
      type == ReminderScheduleType.beforeJamaah.value ||
      type == 'before_prayer' ||
      type == 'before_prayer_start' ||
      type == 'before_prayer_end' ||
      type == 'before_jamaah';
}

bool _isJamaahRule(String type) {
  return type == ReminderScheduleType.beforeJamaah.value ||
      type == ReminderScheduleType.afterJamaah.value ||
      type == 'before_jamaah' ||
      type == 'after_jamaah';
}

bool _isIshaPrayerEndRule(ReminderRule rule) {
  final type = rule.scheduleType;
  return (rule.prayerName ?? rule.anchorPrayer) == 'isha' &&
      (type == ReminderScheduleType.beforePrayerEnd.value ||
          type == 'before_prayer_end');
}

TimeOfDay? _prayerTimeFor(String anchor, DailyPrayerTimes prayerTimes) {
  return switch (anchor) {
    'fajr' => prayerTimes.fajr,
    'sunrise' => prayerTimes.sunrise,
    'dhuhr' => prayerTimes.dhuhr,
    'asr' => prayerTimes.asr,
    'maghrib' => prayerTimes.maghrib,
    'isha' => prayerTimes.isha,
    _ => null,
  };
}

int? _hourFromMinutes(int? minutes) => minutes == null ? null : minutes ~/ 60;

int? _minuteFromMinutes(int? minutes) => minutes == null ? null : minutes % 60;
