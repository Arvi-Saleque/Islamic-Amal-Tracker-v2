import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/type_converters/calendar_day_converter.dart';

void main() {
  group('CalendarDayConverter', () {
    const converter = CalendarDayConverter();

    test('stores only calendar components without timezone conversion', () {
      expect(converter.toSql(DateTime(2026, 8, 26, 23, 59)), '2026-08-26');
      expect(converter.toSql(DateTime.utc(2026, 8, 26, 23, 59)), '2026-08-26');
    });

    test('restores canonical text as local midnight', () {
      final value = converter.fromSql('2026-08-26');

      expect(value, DateTime(2026, 8, 26));
      expect(value.isUtc, isFalse);
    });

    test('rejects malformed or impossible calendar days', () {
      expect(() => converter.fromSql('2026-8-26'), throwsFormatException);
      expect(() => converter.fromSql('2026-02-31'), throwsFormatException);
    });
  });

  group('calendar-day database storage', () {
    late AppDatabase database;

    setUp(() {
      database = AppDatabase.forTesting(NativeDatabase.memory());
    });

    tearDown(() async {
      await database.close();
    });

    test('all history day columns use TEXT storage', () async {
      await database.select(database.prayerLogs).get();

      const columns = <(String, String)>[
        ('daily_amal_logs', 'log_date'),
        ('dhikr_logs', 'log_date'),
        ('reading_logs', 'log_date'),
        ('gunah_logs', 'log_date'),
        ('prayer_logs', 'prayer_date'),
        ('kaza_logs', 'log_date'),
      ];

      for (final (tableName, columnName) in columns) {
        final rows = await database
            .customSelect('PRAGMA table_info($tableName)')
            .get();
        final column = rows.singleWhere(
          (row) => row.read<String>('name') == columnName,
        );

        expect(
          column.read<String>('type').toUpperCase(),
          'TEXT',
          reason: '$tableName.$columnName must be timezone-neutral',
        );
      }
    });

    test('writes a canonical key and enforces one prayer per day', () async {
      final now = DateTime(2026, 8, 26, 10);
      await database
          .into(database.prayerLogs)
          .insert(
            PrayerLogsCompanion.insert(
              id: 'prayer-1',
              prayerDate: DateTime(2026, 8, 26, 23, 59),
              prayerName: 'fajr',
              fardRakat: 2,
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );

      final raw = await database.customSelect('''
            SELECT prayer_date, typeof(prayer_date) AS storage_type
            FROM prayer_logs
          ''').getSingle();

      expect(raw.read<String>('prayer_date'), '2026-08-26');
      expect(raw.read<String>('storage_type'), 'text');

      await expectLater(
        database
            .into(database.prayerLogs)
            .insert(
              PrayerLogsCompanion.insert(
                id: 'prayer-duplicate',
                prayerDate: DateTime(2026, 8, 26, 1),
                prayerName: 'fajr',
                fardRakat: 2,
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            ),
        throwsA(anything),
      );
    });

    test('migrates unix day keys and preserves collision rows', () async {
      await database.select(database.prayerLogs).get();
      final createRow = await database.customSelect('''
            SELECT sql
            FROM sqlite_master
            WHERE type = 'table' AND name = 'prayer_logs'
          ''').getSingle();
      final createSql = createRow.read<String>('sql');
      final oldCreateSql = createSql.replaceFirstMapped(
        RegExp(r'("?prayer_date"?)\s+TEXT\s+NOT\s+NULL'),
        (match) => '${match.group(1)} INTEGER NOT NULL',
      );
      expect(oldCreateSql, isNot(createSql));

      await database.close();
      final midnight = DateTime(2026, 8, 26);
      final noon = DateTime(2026, 8, 26, 12);
      final midnightSeconds = midnight.millisecondsSinceEpoch ~/ 1000;
      final noonSeconds = noon.millisecondsSinceEpoch ~/ 1000;

      database = AppDatabase.forTesting(
        NativeDatabase.memory(
          setup: (sqliteDatabase) {
            sqliteDatabase.execute(oldCreateSql);
            sqliteDatabase.execute('''
              INSERT INTO prayer_logs (
                id, remote_id, prayer_date, prayer_name, fard_rakat,
                fard_status, sync_status, created_at, updated_at, version
              ) VALUES (
                'older-row', 'remote-old', $midnightSeconds, 'fajr', 2,
                'not_marked', 'pending', 100, 100, 1
              )
            ''');
            sqliteDatabase.execute('''
              INSERT INTO prayer_logs (
                id, remote_id, prayer_date, prayer_name, fard_rakat,
                fard_status, sync_status, created_at, updated_at, version
              ) VALUES (
                'winner-row', 'remote-new', $noonSeconds, 'fajr', 2,
                'prayed', 'pending', 200, 200, 2
              )
            ''');
            sqliteDatabase.execute('PRAGMA user_version = 26');
          },
        ),
      );

      final rows = await database.select(database.prayerLogs).get();
      final raw = await database
          .customSelect('SELECT prayer_date FROM prayer_logs')
          .getSingle();
      final backup = await database.customSelect('''
            SELECT id, canonical_day
            FROM _time004_prayer_logs_collisions
          ''').getSingle();
      final version = await database
          .customSelect('PRAGMA user_version')
          .getSingle();

      expect(rows, hasLength(1));
      expect(rows.single.id, 'winner-row');
      expect(rows.single.prayerDate, DateTime(2026, 8, 26));
      expect(raw.read<String>('prayer_date'), '2026-08-26');
      expect(backup.read<String>('id'), 'older-row');
      expect(backup.read<String>('canonical_day'), '2026-08-26');
      expect(version.read<int>('user_version'), 29);

      final byDay =
          await (database.select(database.prayerLogs)..where(
                (row) => row.prayerDate.equalsValue(DateTime(2026, 8, 26, 18)),
              ))
              .get();
      expect(byDay, hasLength(1));
    });
  });
}
