import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';

Future<String> _getSchema26TableSql(String tableName, String dateCol) async {
  final tempDb = AppDatabase.forTesting(NativeDatabase.memory());
  // Force table creation
  await tempDb.customSelect('SELECT 1 FROM $tableName LIMIT 0').get();
  final createRow = await tempDb.customSelect('''
    SELECT sql FROM sqlite_master WHERE type = 'table' AND name = '$tableName'
  ''').getSingle();
  final createSql = createRow.read<String>('sql');
  await tempDb.close();

  final oldSql = createSql.replaceFirstMapped(
    RegExp('("?$dateCol"?)\\s+TEXT\\s+NOT\\s+NULL'),
    (match) => '${match.group(1)} INTEGER NOT NULL',
  );
  if (oldSql == createSql) {
    throw StateError(
      'Could not transform $tableName.$dateCol from TEXT to INTEGER in schema SQL',
    );
  }
  return oldSql;
}

void main() {
  group('C4 Migration: Timezone-neutral calendar day upgrade (schema 26 -> 27)', () {
    late String oldPrayerLogsSql;
    late String oldDailyAmalLogsSql;
    late String oldDhikrLogsSql;
    late String oldKazaLogsSql;

    setUpAll(() async {
      oldPrayerLogsSql = await _getSchema26TableSql(
        'prayer_logs',
        'prayer_date',
      );
      oldDailyAmalLogsSql = await _getSchema26TableSql(
        'daily_amal_logs',
        'log_date',
      );
      oldDhikrLogsSql = await _getSchema26TableSql('dhikr_logs', 'log_date');
      oldKazaLogsSql = await _getSchema26TableSql('kaza_logs', 'log_date');
    });

    test('raw pre-conversion rows are preserved in _raw_v26_* table', () async {
      final db = AppDatabase.forTesting(
        NativeDatabase.memory(
          setup: (rawDb) {
            rawDb.execute(oldPrayerLogsSql);
            // Dhaka (UTC+6) midnight for 2026-08-26 = 2026-08-25 18:00:00 UTC
            rawDb.execute('''
              INSERT INTO prayer_logs (
                id, remote_id, prayer_date, prayer_name, fard_rakat,
                fard_status, sync_status, created_at, updated_at, version
              ) VALUES (
                'dhaka-fajr-1', 'remote-1', 1787680800, 'fajr', 2,
                'prayed', 'pending', 100, 100, 1
              );
            ''');
            rawDb.execute('PRAGMA user_version = 26;');
          },
        ),
      );

      final rows = await db.select(db.prayerLogs).get();
      expect(rows, hasLength(1));
      expect(rows.single.id, 'dhaka-fajr-1');
      expect(rows.single.prayerDate, DateTime(2026, 8, 26));

      // Verify raw table backup exists and holds the original integer timestamp
      final rawBackup = await db
          .customSelect(
            'SELECT id, prayer_date, typeof(prayer_date) AS col_type FROM _raw_v26_prayer_logs',
          )
          .getSingle();
      expect(rawBackup.read<String>('id'), 'dhaka-fajr-1');
      expect(rawBackup.read<int>('prayer_date'), 1787680800);
      expect(rawBackup.read<String>('col_type'), 'integer');

      await db.close();
    });

    test(
      'converts historical midnight timestamps from diverse timezones to correct calendar date',
      () async {
        // Midnight on 2026-08-26 across various global timezones:
        // - Dhaka (+6):        2026-08-25 18:00:00 UTC = 1787680800
        // - India (+5:30):     2026-08-25 18:30:00 UTC = 1787682600
        // - Riyadh (+3):       2026-08-25 21:00:00 UTC = 1787691600
        // - Cairo (+2):        2026-08-25 22:00:00 UTC = 1787695200
        // - London BST (+1):   2026-08-25 23:00:00 UTC = 1787698800
        // - UTC (0):           2026-08-26 00:00:00 UTC = 1787702400
        // - New York EDT (-4): 2026-08-26 04:00:00 UTC = 1787716800
        // - Chicago CDT (-5):  2026-08-26 05:00:00 UTC = 1787720400
        // - Los Angeles (-7):  2026-08-26 07:00:00 UTC = 1787727600
        // - Honolulu (-10):    2026-08-26 10:00:00 UTC = 1787738400
        // - Tokyo (+9):        2026-08-25 15:00:00 UTC = 1787670000
        // - Sydney (+10):      2026-08-25 14:00:00 UTC = 1787666400
        // - Auckland (+12):    2026-08-25 12:00:00 UTC = 1787659200
        final timezoneTimestamps = <String, int>{
          'dhaka': 1787680800,
          'india': 1787682600,
          'riyadh': 1787691600,
          'cairo': 1787695200,
          'london': 1787698800,
          'utc': 1787702400,
          'new_york': 1787716800,
          'chicago': 1787720400,
          'los_angeles': 1787727600,
          'honolulu': 1787738400,
          'tokyo': 1787670000,
          'sydney': 1787666400,
          'auckland': 1787659200,
        };

        for (final entry in timezoneTimestamps.entries) {
          final zone = entry.key;
          final timestamp = entry.value;

          final db = AppDatabase.forTesting(
            NativeDatabase.memory(
              setup: (rawDb) {
                rawDb.execute(oldDailyAmalLogsSql);
                rawDb.execute('''
                INSERT INTO daily_amal_logs (
                  id, remote_id, tracker_item_id, log_date, is_completed, completed_value,
                  sync_status, created_at, updated_at, version
                ) VALUES (
                  '$zone-amal', 'remote-$zone', 'item-quran', $timestamp, 1, 10,
                  'pending', 100, 100, 1
                );
              ''');
                rawDb.execute('PRAGMA user_version = 26;');
              },
            ),
          );

          final rows = await db.select(db.dailyAmalLogs).get();
          expect(rows, hasLength(1));
          expect(
            rows.single.logDate,
            DateTime(2026, 8, 26),
            reason:
                'Timezone $zone with timestamp $timestamp must decode to 2026-08-26',
          );

          final rawText = await db
              .customSelect(
                'SELECT log_date FROM daily_amal_logs WHERE id = ?',
                variables: [Variable.withString('$zone-amal')],
              )
              .getSingle();
          expect(
            rawText.read<String>('log_date'),
            '2026-08-26',
            reason: 'Timezone $zone raw text must be 2026-08-26',
          );

          await db.close();
        }
      },
    );

    test(
      'preserves multi-day consecutive sequences without collision or drift',
      () async {
        // 4 consecutive days in Dhaka (+6):
        // 2026-08-24: 1787508000
        // 2026-08-25: 1787594400
        // 2026-08-26: 1787680800
        // 2026-08-27: 1787767200
        final db = AppDatabase.forTesting(
          NativeDatabase.memory(
            setup: (rawDb) {
              rawDb.execute(oldDhikrLogsSql);
              rawDb.execute('''
              INSERT INTO dhikr_logs (
                id, remote_id, tracker_item_id, log_date, completed_count,
                sync_status, created_at, updated_at, version
              ) VALUES
                ('day-24', 'rem-24', 'item-subhanallah', 1787508000, 33, 'pending', 100, 100, 1),
                ('day-25', 'rem-25', 'item-subhanallah', 1787594400, 33, 'pending', 100, 100, 1),
                ('day-26', 'rem-26', 'item-subhanallah', 1787680800, 100, 'pending', 100, 100, 1),
                ('day-27', 'rem-27', 'item-subhanallah', 1787767200, 33, 'pending', 100, 100, 1);
            ''');
              rawDb.execute('PRAGMA user_version = 26;');
            },
          ),
        );

        final rows = await (db.select(
          db.dhikrLogs,
        )..orderBy([(t) => OrderingTerm.asc(t.logDate)])).get();

        expect(rows, hasLength(4));
        expect(rows[0].logDate, DateTime(2026, 8, 24));
        expect(rows[1].logDate, DateTime(2026, 8, 25));
        expect(rows[2].logDate, DateTime(2026, 8, 26));
        expect(rows[3].logDate, DateTime(2026, 8, 27));

        // No collisions occurred
        final collisions = await db
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type='table' AND name='_time004_dhikr_logs_collisions'",
            )
            .get();
        expect(collisions, isEmpty);

        // Raw backup exists and has all 4 rows
        final rawCount = await db
            .customSelect('SELECT COUNT(*) AS c FROM _raw_v26_dhikr_logs')
            .getSingle();
        expect(rawCount.read<int>('c'), 4);

        await db.close();
      },
    );

    test('handles real same-day duplicate collision safely', () async {
      // Two records for the same prayer on the same calendar day:
      // One marked at midnight (Dhaka +6), another updated later in the day
      final db = AppDatabase.forTesting(
        NativeDatabase.memory(
          setup: (rawDb) {
            rawDb.execute(oldKazaLogsSql);
            final midnightSeconds = 1787680800; // 00:00:00 Dhaka
            final noonSeconds = 1787724000; // 12:00:00 Dhaka
            rawDb.execute('''
              INSERT INTO kaza_logs (
                id, remote_id, prayer_name, log_date, count, version,
                sync_status, created_at, updated_at
              ) VALUES
                ('older-kaza', 'r-old', 'dhuhr', $midnightSeconds, 1, 1, 'pending', 100, 100),
                ('winner-kaza', 'r-win', 'dhuhr', $noonSeconds, 3, 2, 'pending', 200, 300);
            ''');
            rawDb.execute('PRAGMA user_version = 26;');
          },
        ),
      );

      final rows = await db.select(db.kazaLogs).get();
      expect(rows, hasLength(1));
      expect(rows.single.id, 'winner-kaza');
      expect(rows.single.count, 3);
      expect(rows.single.logDate, DateTime(2026, 8, 26));

      final collisionRow = await db
          .customSelect(
            'SELECT id, canonical_day FROM _time004_kaza_logs_collisions',
          )
          .getSingle();
      expect(collisionRow.read<String>('id'), 'older-kaza');
      expect(collisionRow.read<String>('canonical_day'), '2026-08-26');

      final rawCount = await db
          .customSelect('SELECT COUNT(*) AS c FROM _raw_v26_kaza_logs')
          .getSingle();
      expect(rawCount.read<int>('c'), 2);

      await db.close();
    });
  });
}
