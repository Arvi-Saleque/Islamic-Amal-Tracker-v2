import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/notifications/prayer_notification_scheduler.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/presentation/providers/reminders_providers.dart';

void main() {
  group('prayer reminder window scheduling', () {
    test(
      'reports failed days and continues attempting the full window',
      () async {
        final from = DateTime(2026, 5, 31);
        final failedDate = DateTime(2026, 6, 2);
        final attemptedDates = <DateTime>[];

        final result = await runPrayerWindowSchedulingAttempts(
          from: from,
          scheduleDay: (date) async {
            attemptedDates.add(date);
            if (date == failedDate) {
              throw StateError('temporary fetch failure');
            }
          },
        );

        expect(attemptedDates, hasLength(prayerRelativeScheduleWindowDays));
        expect(result.attemptedDays, prayerRelativeScheduleWindowDays);
        expect(result.scheduledDays, prayerRelativeScheduleWindowDays - 1);
        expect(result.failedDays, [failedDate]);
        expect(result.isComplete, isFalse);
      },
    );

    test('saves the daily marker only after a complete schedule', () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);
      final date = DateTime(2026, 5, 31);

      await savePrayerWindowDayIfComplete(
        database: database,
        date: date,
        result: PrayerWindowScheduleResult(
          attemptedDays: prayerRelativeScheduleWindowDays,
          scheduledDays: prayerRelativeScheduleWindowDays - 1,
          failedDays: [DateTime(2026, 6, 2)],
        ),
      );

      expect(await _readLastWindowDay(database), isNull);

      await savePrayerWindowDayIfComplete(
        database: database,
        date: date,
        result: const PrayerWindowScheduleResult(
          attemptedDays: prayerRelativeScheduleWindowDays,
          scheduledDays: prayerRelativeScheduleWindowDays,
          failedDays: [],
        ),
      );

      expect(await _readLastWindowDay(database), '2026-05-31');
    });

    test('clears an existing daily marker before retry scheduling', () async {
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(database.close);

      await database
          .into(database.appSettings)
          .insert(
            AppSettingsCompanion.insert(
              key: 'prayer.notify.last_window_day',
              value: '2026-05-31',
              updatedAt: Value(DateTime.now()),
            ),
          );

      await clearPrayerWindowDayForRetry(database);

      expect(await _readLastWindowDay(database), isNull);
    });
  });

  group('reminder beep channel v5 migration gate', () {
    test('does not mark migration done after a partial prayer window', () {
      final shouldMark = shouldMarkBeepChannelMigrationV5Done(
        needsBeepChannelMigration: true,
        hasPrayerLocation: true,
        hasEnabledPrayerRelativeRules: true,
        prayerWindowResult: PrayerWindowScheduleResult(
          attemptedDays: prayerRelativeScheduleWindowDays,
          scheduledDays: prayerRelativeScheduleWindowDays - 1,
          failedDays: [DateTime(2026, 6, 2)],
        ),
      );

      expect(shouldMark, isFalse);
    });

    test('marks migration done after a complete prayer window', () {
      const completeResult = PrayerWindowScheduleResult(
        attemptedDays: prayerRelativeScheduleWindowDays,
        scheduledDays: prayerRelativeScheduleWindowDays,
        failedDays: [],
      );

      expect(
        shouldMarkBeepChannelMigrationV5Done(
          needsBeepChannelMigration: true,
          hasPrayerLocation: true,
          hasEnabledPrayerRelativeRules: true,
          prayerWindowResult: completeResult,
        ),
        isTrue,
      );
    });

    test('allows skipped prayer scheduling without location or rules', () {
      expect(
        shouldMarkBeepChannelMigrationV5Done(
          needsBeepChannelMigration: true,
          hasPrayerLocation: false,
          hasEnabledPrayerRelativeRules: true,
          prayerWindowResult: null,
        ),
        isTrue,
      );
      expect(
        shouldMarkBeepChannelMigrationV5Done(
          needsBeepChannelMigration: true,
          hasPrayerLocation: true,
          hasEnabledPrayerRelativeRules: false,
          prayerWindowResult: null,
        ),
        isTrue,
      );
    });
  });

  group('reminder default sound channel v6 migration gate', () {
    test('does not mark v6 migration done after a partial prayer window', () {
      final shouldMark = shouldMarkDefaultSoundChannelMigrationV6Done(
        needsDefaultSoundMigration: true,
        hasPrayerLocation: true,
        hasEnabledPrayerRelativeRules: true,
        prayerWindowResult: PrayerWindowScheduleResult(
          attemptedDays: prayerRelativeScheduleWindowDays,
          scheduledDays: prayerRelativeScheduleWindowDays - 1,
          failedDays: [DateTime(2026, 6, 2)],
        ),
      );

      expect(shouldMark, isFalse);
    });

    test('marks v6 migration done after a complete prayer window', () {
      const completeResult = PrayerWindowScheduleResult(
        attemptedDays: prayerRelativeScheduleWindowDays,
        scheduledDays: prayerRelativeScheduleWindowDays,
        failedDays: [],
      );

      expect(
        shouldMarkDefaultSoundChannelMigrationV6Done(
          needsDefaultSoundMigration: true,
          hasPrayerLocation: true,
          hasEnabledPrayerRelativeRules: true,
          prayerWindowResult: completeResult,
        ),
        isTrue,
      );
    });
  });
}

Future<String?> _readLastWindowDay(AppDatabase database) async {
  final setting =
      await (database.select(database.appSettings)
            ..where((row) => row.key.equals('prayer.notify.last_window_day')))
          .getSingleOrNull();
  return setting?.value;
}
