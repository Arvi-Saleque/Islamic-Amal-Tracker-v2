import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_same_minute_policy.dart';

ReminderRule _rule(
  String id, {
  DeliveryMode mode = DeliveryMode.gentleBeep,
  int hour = 22,
  int minute = 0,
  String? days,
  DateTime? createdAt,
  bool enabled = true,
  String scheduleType = 'fixed_time',
}) {
  final created = createdAt ?? DateTime(2026, 1, 1);
  return ReminderRule(
    id: id,
    remoteId: id,
    targetType: ReminderTargetType.custom.value,
    targetId: id,
    title: id,
    scheduleType: scheduleType,
    hour: hour,
    minute: minute,
    fixedTimeMinutes: hour * 60 + minute,
    daysOfWeek: days,
    isEnabled: enabled,
    syncStatus: SyncStatus.pending.value,
    createdAt: created,
    updatedAt: created,
    version: 1,
    isCore: false,
    canDisable: true,
    deliveryMode: mode.value,
    snoozePolicy: SnoozePolicy.tenMinutes.value,
    tone: ReminderTone.defaultTone.value,
    vibrationEnabled: true,
  );
}

void main() {
  group('sameMinuteQuietModeFor', () {
    test('older gentle keeps the sound, the newer one goes quiet', () {
      final older = _rule('a', createdAt: DateTime(2026, 1, 1));
      final newer = _rule('b', createdAt: DateTime(2026, 2, 1));
      final all = [older, newer];

      expect(sameMinuteQuietModeFor(older, all), isNull);
      expect(
        sameMinuteQuietModeFor(newer, all),
        DeliveryMode.silentNotification,
      );
    });

    test('the louder mode wins regardless of age', () {
      final gentle = _rule('a', createdAt: DateTime(2025, 1, 1));
      final strong = _rule('b', mode: DeliveryMode.strongAlarm);
      final fullScreen = _rule('c', mode: DeliveryMode.gentleFullScreen);
      final all = [gentle, strong, fullScreen];

      expect(sameMinuteQuietModeFor(strong, all), isNull);
      expect(
        sameMinuteQuietModeFor(fullScreen, all),
        DeliveryMode.silentFullScreen,
      );
      expect(
        sameMinuteQuietModeFor(gentle, all),
        DeliveryMode.silentNotification,
      );
    });

    test('silent rules never quiet anyone and are never changed', () {
      final silent = _rule('a', mode: DeliveryMode.silentNotification);
      final gentle = _rule('b', createdAt: DateTime(2026, 6, 1));
      final all = [silent, gentle];

      expect(sameMinuteQuietModeFor(gentle, all), isNull);
      expect(sameMinuteQuietModeFor(silent, all), isNull);
    });

    test(
      'different minute, disabled or prayer-relative rules do not count',
      () {
        final mine = _rule('mine', createdAt: DateTime(2026, 6, 1));
        final others = [
          _rule('later', minute: 1),
          _rule('off', enabled: false),
          _rule('prayer', scheduleType: 'after_prayer_start'),
          mine,
        ];

        expect(sameMinuteQuietModeFor(mine, others), isNull);
      },
    );

    test('quiet only when the louder rule covers every day', () {
      final fridayOnly = _rule('friday', days: '5');
      final daily = _rule('daily', createdAt: DateTime(2026, 6, 1));
      // The older Friday rule does not ring on other days, so the daily one
      // keeps its sound.
      expect(sameMinuteQuietModeFor(daily, [fridayOnly, daily]), isNull);

      final dailyOld = _rule('daily-old');
      final fridayNew = _rule(
        'friday-new',
        days: '5',
        createdAt: DateTime(2026, 6, 1),
      );
      expect(
        sameMinuteQuietModeFor(fridayNew, [dailyOld, fridayNew]),
        DeliveryMode.silentNotification,
      );
    });
  });

  test('sameMinuteFixedReminders finds overlapping reminders only', () {
    final rules = [
      _rule('daily'),
      _rule('monday', days: '1'),
      _rule('other-time', minute: 30),
      _rule('self'),
    ];

    final fridayClashes = sameMinuteFixedReminders(
      rules: rules,
      hour: 22,
      minute: 0,
      days: const [5],
      excludeRuleId: 'self',
    );
    expect(fridayClashes.map((rule) => rule.id), ['daily']);

    final everyDay = sameMinuteFixedReminders(
      rules: rules,
      hour: 22,
      minute: 0,
      days: const [],
      excludeRuleId: 'self',
    );
    expect(everyDay.map((rule) => rule.id), ['daily', 'monday']);
  });
}
