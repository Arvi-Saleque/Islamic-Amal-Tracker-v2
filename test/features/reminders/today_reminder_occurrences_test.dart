import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_en.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/today_reminder_occurrences.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_occurrence_metadata.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/widgets/reminder_schedule_helpers.dart';
import 'package:islamic_amal_tracker_v2/src/features/smart/data/smart_event_types.dart';

void main() {
  final monday = DateTime(2026, 6, 1, 12);

  test('includes all fixed-time daily reminders for today', () {
    final result = _resolve(
      now: monday,
      rules: [
        _rule(id: 'morning', hour: 8),
        _rule(id: 'evening', hour: 18),
      ],
    );

    expect(result.upcoming.map((item) => item.rule.id), ['evening']);
    expect(result.earlier.map((item) => item.rule.id), ['morning']);
  });

  test('excludes tomorrow-only weekly occurrences', () {
    final result = _resolve(
      now: monday,
      rules: [_rule(id: 'tuesday', hour: 8, repeatDays: '2')],
    );

    expect(result.upcoming, isEmpty);
    expect(result.earlier, isEmpty);
  });

  test('includes weekly rule only when today is selected', () {
    final result = _resolve(
      now: monday,
      rules: [
        _rule(id: 'monday', hour: 18, repeatDays: '1'),
        _rule(id: 'tuesday', hour: 18, repeatDays: '2'),
      ],
    );

    expect(result.upcoming.map((item) => item.rule.id), ['monday']);
  });

  test('resolves exact prayer-relative occurrence time', () {
    final result = _resolve(
      now: monday,
      rules: [
        _rule(
          id: 'fajr',
          scheduleType: ReminderScheduleType.beforePrayerStart.value,
          prayerName: 'fajr',
          offsetMinutes: 10,
        ),
      ],
      hasPrayerLocation: true,
      todayPrayerTimes: _prayerTimes(monday),
    );

    expect(result.earlier.single.triggerAt, DateTime(2026, 6, 1, 4, 50));
    expect(result.hasUnresolvedPrayerRelativeReminders, isFalse);
  });

  test(
    'flags unresolved prayer-relative reminder when location is missing',
    () {
      final result = _resolve(
        now: monday,
        rules: [
          _rule(
            id: 'fajr',
            scheduleType: ReminderScheduleType.beforePrayerStart.value,
            prayerName: 'fajr',
            offsetMinutes: 10,
          ),
        ],
      );

      expect(result.upcoming, isEmpty);
      expect(result.earlier, isEmpty);
      expect(result.hasUnresolvedPrayerRelativeReminders, isTrue);
    },
  );

  test('sorts upcoming ascending and earlier descending', () {
    final result = _resolve(
      now: monday,
      rules: [
        _rule(id: 'late', hour: 20),
        _rule(id: 'early', hour: 6),
        _rule(id: 'soon', hour: 13),
        _rule(id: 'recent', hour: 10),
      ],
    );

    expect(result.upcoming.map((item) => item.rule.id), ['soon', 'late']);
    expect(result.earlier.map((item) => item.rule.id), ['recent', 'early']);
  });

  test('uses stable rule id and trigger milliseconds occurrence identity', () {
    final triggerAt = DateTime(2026, 6, 1, 18);

    expect(
      todayReminderOccurrenceId('evening', triggerAt),
      'evening:${triggerAt.millisecondsSinceEpoch}',
    );
    expect(
      reminderOccurrenceId(
        'evening',
        triggerAt.add(const Duration(minutes: 1)),
      ),
      isNot(reminderOccurrenceId('evening', triggerAt)),
    );
  });

  test('joins dismissed event to exact occurrence', () {
    final triggerAt = DateTime(2026, 6, 1, 8);
    final result = _resolve(
      now: monday,
      rules: [_rule(id: 'morning', hour: 8)],
      events: [
        _event(
          ruleId: 'morning',
          scheduledFor: triggerAt,
          actionTaken: SmartReminderActionTaken.dismissed.value,
          dismissedAt: triggerAt.add(const Duration(minutes: 1)),
        ),
      ],
    );

    expect(result.earlier.single.status, TodayReminderStatus.dismissed);
  });

  test('shows fired occurrence as triggered', () {
    final triggerAt = DateTime(2026, 6, 1, 8);
    final result = _resolve(
      now: monday,
      rules: [_rule(id: 'morning', hour: 8)],
      events: [
        _event(
          ruleId: 'morning',
          scheduledFor: triggerAt,
          firedAt: triggerAt.add(const Duration(seconds: 2)),
        ),
      ],
    );

    expect(result.earlier.single.status, TodayReminderStatus.triggered);
  });

  test('shows overdue untouched occurrence as missed', () {
    final result = _resolve(
      now: monday,
      rules: [_rule(id: 'morning', hour: 8)],
    );
    final l10n = AppLocalizationsEn();

    expect(result.earlier.single.status, TodayReminderStatus.missed);
    expect(
      formatTodayReminderStatus(l10n, result.earlier.single.status),
      'Missed',
    );
  });

  test('shows snoozed occurrence as snoozed', () {
    final triggerAt = DateTime(2026, 6, 1, 8);
    final result = _resolve(
      now: monday,
      rules: [_rule(id: 'morning', hour: 8)],
      events: [
        _event(
          ruleId: 'morning',
          scheduledFor: triggerAt,
          actionTaken: SmartReminderActionTaken.snoozed.value,
          snoozedAt: triggerAt.add(const Duration(minutes: 1)),
        ),
      ],
    );

    expect(result.earlier.single.status, TodayReminderStatus.snoozed);
  });

  test('completed status wins over prior lifecycle states', () {
    final triggerAt = DateTime(2026, 6, 1, 8);
    final result = _resolve(
      now: monday,
      rules: [_rule(id: 'morning', hour: 8)],
      events: [
        _event(
          ruleId: 'morning',
          scheduledFor: triggerAt,
          actionTaken: SmartReminderActionTaken.dismissed.value,
          firedAt: triggerAt,
          dismissedAt: triggerAt.add(const Duration(minutes: 1)),
          completedAfterAt: triggerAt.add(const Duration(minutes: 2)),
        ),
      ],
    );

    expect(result.earlier.single.status, TodayReminderStatus.completed);
  });

  test('formats localized-style remaining time values', () {
    final l10n = AppLocalizationsEn();

    expect(
      formatReminderRelativeTime(l10n, const Duration(minutes: 5)),
      'in 5m',
    );
    expect(
      formatReminderRelativeTime(l10n, const Duration(minutes: 80)),
      'in 1h 20m',
    );
    expect(formatReminderRelativeTime(l10n, const Duration(hours: 2)), 'in 2h');
    expect(formatReminderRelativeTime(l10n, Duration.zero), 'now');
    expect(
      formatReminderRelativeTime(
        l10n,
        const Duration(minutes: -10),
        past: true,
      ),
      'triggered 10m ago',
    );
  });

  test('formats persisted gentle delivery mode as Gentle', () {
    final l10n = AppLocalizationsEn();

    expect(
      formatReminderDeliveryLabel(l10n, DeliveryMode.gentleBeep),
      'Gentle',
    );
    expect(formatReminderDeliveryLabelFromValue(l10n, 'gentle_beep'), 'Gentle');
  });
}

TodayReminderOccurrencesResult _resolve({
  required DateTime now,
  required List<ReminderRule> rules,
  List<SmartReminderEvent> events = const [],
  bool hasPrayerLocation = false,
  DailyPrayerTimes? todayPrayerTimes,
}) {
  return resolveTodayReminderOccurrences(
    rules: rules,
    events: events,
    now: now,
    hasPrayerLocation: hasPrayerLocation,
    todayPrayerTimes: todayPrayerTimes,
    tomorrowPrayerTimes: null,
    jamaahSettings: null,
  );
}

ReminderRule _rule({
  required String id,
  int? hour,
  int minute = 0,
  String scheduleType = 'fixed_time',
  String? repeatDays,
  String? prayerName,
  int? offsetMinutes,
}) {
  final now = DateTime(2026, 6, 1);
  return ReminderRule(
    id: id,
    remoteId: 'remote_$id',
    targetType: ReminderTargetType.custom.value,
    targetId: 'target_$id',
    title: id,
    isCore: false,
    canDisable: true,
    deliveryMode: DeliveryMode.gentleBeep.value,
    prayerName: prayerName,
    offsetMinutes: offsetMinutes,
    repeatDays: repeatDays,
    snoozePolicy: SnoozePolicy.disabled.value,
    vibrationEnabled: true,
    requireDhikrMission: false,
    scheduleType: scheduleType,
    hour: hour,
    minute: hour == null ? null : minute,
    tone: ReminderTone.defaultTone.value,
    isEnabled: true,
    syncStatus: SyncStatus.synced.value,
    createdAt: now,
    updatedAt: now,
    version: 1,
  );
}

SmartReminderEvent _event({
  required String ruleId,
  required DateTime scheduledFor,
  String? actionTaken,
  DateTime? firedAt,
  DateTime? snoozedAt,
  DateTime? dismissedAt,
  DateTime? completedAfterAt,
}) {
  return SmartReminderEvent(
    id: 'event_$ruleId',
    remoteId: 'remote_event_$ruleId',
    reminderRuleId: ruleId,
    targetType: 'custom',
    reminderType: 'fixed_time',
    scheduledFor: scheduledFor,
    firedAt: firedAt,
    snoozedAt: snoozedAt,
    dismissedAt: dismissedAt,
    completedAfterAt: completedAfterAt,
    actionTaken: actionTaken,
    syncStatus: SyncStatus.synced.value,
    createdAt: scheduledFor,
    updatedAt: scheduledFor,
    version: 1,
  );
}

DailyPrayerTimes _prayerTimes(DateTime date) {
  return DailyPrayerTimes(
    date: date,
    fajr: const TimeOfDay(hour: 5, minute: 0),
    sunrise: const TimeOfDay(hour: 6, minute: 15),
    dhuhr: const TimeOfDay(hour: 12, minute: 15),
    asr: const TimeOfDay(hour: 16, minute: 30),
    maghrib: const TimeOfDay(hour: 18, minute: 20),
    isha: const TimeOfDay(hour: 19, minute: 45),
    timezone: 'Asia/Dhaka',
    methodName: 'test',
  );
}
