import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';

/// gunah_logs as schema 27 created it: the current table plus the old
/// UNIQUE(tracker_item_id, log_date).
Future<String> _schema27GunahLogsSql() async {
  final tempDb = AppDatabase.forTesting(NativeDatabase.memory());
  await tempDb.customSelect('SELECT 1 FROM gunah_logs LIMIT 0').get();
  final row = await tempDb.customSelect('''
    SELECT sql FROM sqlite_master WHERE type = 'table' AND name = 'gunah_logs'
  ''').getSingle();
  await tempDb.close();
  final sql = row.read<String>('sql').trimRight();
  expect(sql.endsWith(')'), isTrue);
  return '${sql.substring(0, sql.length - 1)}, UNIQUE(tracker_item_id, log_date))';
}

String _insert(String id, String type) =>
    '''
  INSERT INTO gunah_logs (
    id, remote_id, tracker_item_id, log_date, status, reflection_type,
    mood, sync_status, created_at, updated_at, version
  ) VALUES (
    '$id', 'remote-$id', 'item-1', '2026-10-20', 'clean_day', '$type',
    'calm', 'synced', 100, 100, 3
  )
''';

void main() {
  late String oldSql;

  setUpAll(() async {
    oldSql = await _schema27GunahLogsSql();
  });

  test('schema 28 keeps every reflection row and drops the old rule', () async {
    final db = AppDatabase.forTesting(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(oldSql);
          raw.execute(_insert('daily-1', 'daily_reflection'));
          raw.execute('PRAGMA user_version = 27');
        },
      ),
    );
    addTearDown(db.close);

    final rows = await db.select(db.gunahLogs).get();
    expect(rows.single.id, 'daily-1');
    expect(rows.single.mood, 'calm');
    expect(rows.single.version, 3);
    expect(rows.single.remoteId, 'remote-daily-1');

    // Two self-corrections on the same item and day are now allowed.
    await db.customStatement(_insert('fix-1', 'self_correction'));
    await db.customStatement(_insert('fix-2', 'self_correction'));
    expect(await db.select(db.gunahLogs).get(), hasLength(3));

    // A second daily reflection for that item and day is still refused.
    await expectLater(
      db.customStatement(_insert('daily-2', 'daily_reflection')),
      throwsA(anything),
    );

    final indexes = await db.customSelect('''
      SELECT name FROM sqlite_master
      WHERE type = 'index' AND tbl_name = 'gunah_logs'
    ''').get();
    final names = indexes.map((row) => row.read<String>('name')).toSet();
    expect(names, contains('uq_gunah_logs_item_day_type'));
    expect(names, contains('idx_gunah_logs_item_date'));

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 30);
  });

  test('a new database has the same rule', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.select(db.gunahLogs).get();

    await db.customStatement(_insert('fix-1', 'self_correction'));
    await db.customStatement(_insert('fix-2', 'self_correction'));
    await db.customStatement(_insert('daily-1', 'daily_reflection'));
    await expectLater(
      db.customStatement(_insert('daily-2', 'daily_reflection')),
      throwsA(anything),
    );
  });
}
