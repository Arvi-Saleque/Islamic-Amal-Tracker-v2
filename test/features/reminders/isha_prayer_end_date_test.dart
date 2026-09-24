import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/jamaah_settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/notifications/prayer_notification_scheduler.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_anchor.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/today_reminder_occurrences.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/providers/reminders_providers.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  const jamaahSettings = JamaahSettings(
    regularTimes: {},
    overrideDate: null,
    overrideTimes: {},
  );

  setUpAll(() {
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Dhaka'));
  });

  group('Isha prayer-end date resolution', () {
    test('anchor uses the following calendar day and next Fajr', () {
      final prayerDate = DateTime(2026, 6, 2);
      final anchor = resolvePrayerEndAnchor(
        prayerName: 'isha',
        prayerDate: prayerDate,
        prayerTimes: _times(prayerDate, fajrHour: 4, fajrMinute: 10),
        nextDayPrayerTimes: _times(
          DateTime(2026, 6, 3),
          fajrHour: 4,
          fajrMinute: 5,
        ),
      );

      expect(anchor?.date, DateTime(2026, 6, 3));
      expect(anchor?.time, const TimeOfDay(hour: 4, minute: 5));
      expect(anchor?.toLocalDateTime(), DateTime(2026, 6, 3, 4, 5));
    });

    test('does not fall back to the current day Fajr', () {
      final prayerDate = DateTime(2026, 6, 2);

      expect(
        resolvePrayerEndAnchor(
          prayerName: 'isha',
          prayerDate: prayerDate,
          prayerTimes: _times(prayerDate, fajrHour: 4, fajrMinute: 10),
          nextDayPrayerTimes: null,
        ),
        isNull,
      );
    });

    test('scheduler places before-Isha-end reminder on next day', () {
      final prayerDate = DateTime(2026, 6, 2);
      final scheduledAt = resolvePrayerRuleNotifyTime(
        _ishaEndRule(),
        _times(prayerDate, fajrHour: 4, fajrMinute: 10),
        _times(DateTime(2026, 6, 3), fajrHour: 4, fajrMinute: 5),
        jamaahSettings,
        prayerDate,
      );

      expect(scheduledAt, isNotNull);
      expect(scheduledAt!.year, 2026);
      expect(scheduledAt.month, 6);
      expect(scheduledAt.day, 3);
      expect(scheduledAt.hour, 3);
      expect(scheduledAt.minute, 35);
      expect(scheduledAt.location.name, 'Asia/Dhaka');
    });

    test('next occurrence display crosses midnight correctly', () {
      final prayerDate = DateTime(2026, 6, 2);
      final next = calculateNextOccurrence(
        rule: _ishaEndRule(),
        now: DateTime(2026, 6, 2, 22),
        hasLocation: true,
        todayTimes: _times(prayerDate, fajrHour: 4, fajrMinute: 10),
        tomorrowTimes: _times(DateTime(2026, 6, 3), fajrHour: 4, fajrMinute: 5),
        jamaahSettings: null,
      );

      expect(next, DateTime(2026, 6, 3, 3, 35));
    });

    test('per-date occurrence crosses midnight correctly', () {
      final prayerDate = DateTime(2026, 6, 2);
      final occurrence = calculateReminderOccurrenceForDate(
        rule: _ishaEndRule(),
        date: prayerDate,
        hasPrayerLocation: true,
        prayerTimes: _times(prayerDate, fajrHour: 4, fajrMinute: 10),
        tomorrowPrayerTimes: _times(
          DateTime(2026, 6, 3),
          fajrHour: 4,
          fajrMinute: 5,
        ),
        jamaahSettings: null,
      );

      expect(occurrence, DateTime(2026, 6, 3, 3, 35));
    });

    test('Today timeline uses the previous Isha occurrence', () {
      final yesterday = DateTime(2026, 6, 2);
      final today = DateTime(2026, 6, 3);
      final result = resolveTodayReminderOccurrences(
        rules: [_ishaEndRule()],
        events: const [],
        now: DateTime(2026, 6, 3, 2),
        hasPrayerLocation: true,
        yesterdayPrayerTimes: _times(yesterday, fajrHour: 4, fajrMinute: 10),
        todayPrayerTimes: _times(today, fajrHour: 4, fajrMinute: 5),
        tomorrowPrayerTimes: _times(
          DateTime(2026, 6, 4),
          fajrHour: 4,
          fajrMinute: 3,
        ),
        jamaahSettings: null,
      );

      expect(result.hasUnresolvedPrayerRelativeReminders, isFalse);
      expect(result.upcoming, hasLength(1));
      expect(result.upcoming.single.triggerAt, DateTime(2026, 6, 3, 3, 35));
    });
  });
}

DailyPrayerTimes _times(
  DateTime date, {
  required int fajrHour,
  required int fajrMinute,
}) {
  return DailyPrayerTimes(
    date: date,
    fajr: TimeOfDay(hour: fajrHour, minute: fajrMinute),
    sunrise: const TimeOfDay(hour: 5, minute: 30),
    dhuhr: const TimeOfDay(hour: 12, minute: 5),
    asr: const TimeOfDay(hour: 16, minute: 20),
    maghrib: const TimeOfDay(hour: 18, minute: 40),
    isha: const TimeOfDay(hour: 20, minute: 10),
    timezone: 'Asia/Dhaka',
    methodName: 'Test',
  );
}

ReminderRule _ishaEndRule() {
  final timestamp = DateTime(2026, 6, 1);
  return ReminderRule(
    id: 'isha-end-rule',
    remoteId: 'isha-end-rule',
    targetType: ReminderTargetType.prayer.value,
    targetId: 'isha',
    title: 'Before Isha ends',
    isCore: false,
    canDisable: true,
    deliveryMode: DeliveryMode.gentleBeep.value,
    prayerName: 'isha',
    offsetMinutes: 30,
    snoozePolicy: SnoozePolicy.disabled.value,
    vibrationEnabled: true,
    scheduleType: ReminderScheduleType.beforePrayerEnd.value,
    tone: ReminderTone.defaultTone.value,
    isEnabled: true,
    syncStatus: 'pending',
    createdAt: timestamp,
    updatedAt: timestamp,
    version: 1,
  );
}
