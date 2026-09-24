import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/jamaah_settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/notifications/prayer_notification_scheduler.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_zone.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_window_resolver.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/today_reminder_occurrences.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/providers/reminders_providers.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  late tz.Location newYork;

  setUpAll(() {
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Dhaka'));
    newYork = tz.getLocation('America/New_York');
  });

  test('prayer wall-clock time uses the result timezone, not device local', () {
    final result = prayerWallClockDateTime(
      date: DateTime(2026, 1, 15),
      time: const TimeOfDay(hour: 5, minute: 30),
      timezone: 'America/New_York',
    );

    expect(result.location.name, 'America/New_York');
    expect((result.hour, result.minute), (5, 30));
    expect(result.toUtc(), DateTime.utc(2026, 1, 15, 10, 30));
  });

  test('invalid legacy timezone falls back to the device timezone', () {
    final result = prayerWallClockDateTime(
      date: DateTime(2026, 1, 15),
      time: const TimeOfDay(hour: 5, minute: 30),
      timezone: 'Unknown/Legacy',
    );

    expect(result.location.name, 'Asia/Dhaka');
    expect((result.hour, result.minute), (5, 30));
  });

  test('notification scheduler resolves a selected-location instant', () {
    final date = DateTime(2026, 1, 15);

    final result = resolvePrayerRuleNotifyTime(
      _afterFajrRule(),
      _times(date, timezone: 'America/New_York'),
      null,
      _jamaahSettings,
      date,
    );

    expect(result, isNotNull);
    expect(result!.location.name, 'America/New_York');
    expect((result.hour, result.minute), (5, 30));
    expect(result.toUtc(), DateTime.utc(2026, 1, 15, 10, 30));
  });

  test('next-occurrence provider compares cross-timezone instants', () {
    final date = DateTime(2026, 1, 15);
    final now = tz.TZDateTime(newYork, 2026, 1, 15, 4);

    final result = calculateNextOccurrence(
      rule: _afterFajrRule(),
      now: now,
      hasLocation: true,
      todayTimes: _times(date, timezone: 'America/New_York'),
      tomorrowTimes: _times(
        DateTime(2026, 1, 16),
        timezone: 'America/New_York',
      ),
      jamaahSettings: null,
    );

    expect(result, isA<tz.TZDateTime>());
    final zoned = result! as tz.TZDateTime;
    expect(zoned.location.name, 'America/New_York');
    expect((zoned.hour, zoned.minute), (5, 30));
    expect(zoned.difference(now), const Duration(hours: 1, minutes: 30));
  });

  test('Today occurrence keeps the selected-location timezone', () {
    final date = DateTime(2026, 1, 15);

    final result = calculateReminderOccurrenceForDate(
      rule: _afterFajrRule(),
      date: date,
      hasPrayerLocation: true,
      prayerTimes: _times(date, timezone: 'America/New_York'),
      tomorrowPrayerTimes: null,
      jamaahSettings: null,
    );

    expect(result, isA<tz.TZDateTime>());
    final zoned = result! as tz.TZDateTime;
    expect(zoned.location.name, 'America/New_York');
    expect(zoned.toUtc(), DateTime.utc(2026, 1, 15, 10, 30));
  });

  test('prayer windows compare the same instant across device timezones', () {
    final date = DateTime(2026, 1, 15);
    final times = _times(date, timezone: 'America/New_York');
    final selectedLocationNow = tz.TZDateTime(newYork, 2026, 1, 15, 5, 15);
    final deviceNow = tz.TZDateTime.from(selectedLocationNow, tz.local);

    final current = const PrayerWindowResolver().resolveCurrentWindow(
      times,
      deviceNow,
    );

    expect(current, isNotNull);
    expect(current!.type, PrayerWindowType.fajr);
    expect((current.startTime.hour, current.startTime.minute), (5, 0));
    expect(current.startTime.toUtc(), DateTime.utc(2026, 1, 15, 10));
  });
}

const _jamaahSettings = JamaahSettings(
  regularTimes: {},
  overrideDate: null,
  overrideTimes: {},
);

DailyPrayerTimes _times(DateTime date, {required String timezone}) {
  return DailyPrayerTimes(
    date: date,
    fajr: const TimeOfDay(hour: 5, minute: 0),
    sunrise: const TimeOfDay(hour: 7, minute: 0),
    dhuhr: const TimeOfDay(hour: 12, minute: 0),
    asr: const TimeOfDay(hour: 15, minute: 0),
    maghrib: const TimeOfDay(hour: 17, minute: 0),
    isha: const TimeOfDay(hour: 19, minute: 0),
    timezone: timezone,
    methodName: 'Test',
  );
}

ReminderRule _afterFajrRule() {
  final timestamp = DateTime(2026, 1, 1);
  return ReminderRule(
    id: 'after-fajr-rule',
    remoteId: 'after-fajr-rule',
    targetType: ReminderTargetType.prayer.value,
    targetId: 'fajr',
    title: 'After Fajr',
    isCore: false,
    canDisable: true,
    deliveryMode: DeliveryMode.gentleBeep.value,
    prayerName: 'fajr',
    offsetMinutes: 30,
    snoozePolicy: SnoozePolicy.disabled.value,
    vibrationEnabled: true,
    scheduleType: ReminderScheduleType.afterPrayer.value,
    tone: ReminderTone.defaultTone.value,
    isEnabled: true,
    syncStatus: 'pending',
    createdAt: timestamp,
    updatedAt: timestamp,
    version: 1,
  );
}
