import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';

/// plan_blocks as schema 29 created it: the current table without
/// builtin_key.
Future<String> _schema29PlanBlocksSql() async {
  final tempDb = AppDatabase.forTesting(NativeDatabase.memory());
  await tempDb.customSelect('SELECT 1 FROM plan_blocks LIMIT 0').get();
  final row = await tempDb.customSelect('''
    SELECT sql FROM sqlite_master WHERE type = 'table' AND name = 'plan_blocks'
  ''').getSingle();
  await tempDb.close();
  final sql = row.read<String>('sql');
  final withoutColumn = sql.replaceFirst(
    RegExp(r'"builtin_key" TEXT NULL,\s*'),
    '',
  );
  expect(withoutColumn, isNot(contains('builtin_key')));
  return withoutColumn;
}

String _insert(String id, {String? builtinKey, String deletedAt = 'NULL'}) {
  final key = builtinKey == null ? 'NULL' : "'$builtinKey'";
  return '''
  INSERT INTO plan_blocks (
    id, remote_id, title, category, start_anchor, start_minutes,
    end_anchor, end_minutes, sync_status, created_at, updated_at, version
    ${builtinKey == null && deletedAt == 'NULL' ? '' : ', builtin_key, deleted_at'}
  ) VALUES (
    '$id', '$id', 'Study', 'study', 'fixed', 480, 'fixed', 540, 'synced',
    100, 100, 2
    ${builtinKey == null && deletedAt == 'NULL' ? '' : ', $key, $deletedAt'}
  )
''';
}

void main() {
  late String oldSql;

  setUpAll(() async {
    oldSql = await _schema29PlanBlocksSql();
  });

  test('schema 30 adds builtin_key and keeps the blocks', () async {
    final db = AppDatabase.forTesting(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(oldSql);
          raw.execute(_insert('block-1'));
          raw.execute('PRAGMA user_version = 29');
        },
      ),
    );
    addTearDown(db.close);

    final rows = await db.select(db.planBlocks).get();
    expect(rows.single.id, 'block-1');
    expect(rows.single.version, 2);
    expect(rows.single.builtinKey, isNull);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 31);

    final index = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'index' "
          "AND name = 'uq_plan_blocks_builtin_key'",
        )
        .get();
    expect(index, hasLength(1));
  });

  test('one live row per built-in key; deleted rows do not count', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await db.customStatement(_insert('a', builtinKey: 'after_fajr'));
    await db.customStatement(
      _insert('b', builtinKey: 'after_fajr', deletedAt: '200'),
    );
    await db.customStatement(_insert('c', builtinKey: 'after_asr'));
    await db.customStatement(_insert('d'));
    await db.customStatement(_insert('e'));

    await expectLater(
      db.customStatement(_insert('f', builtinKey: 'after_fajr')),
      throwsA(anything),
    );
    expect(await db.select(db.planBlocks).get(), hasLength(5));
  });
}
