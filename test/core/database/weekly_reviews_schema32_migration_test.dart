import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';

/// Every CREATE statement of the current schema except the schema 32
/// weekly reviews, i.e. a schema 31 database.
Future<List<String>> _schema31Sql() async {
  final tempDb = AppDatabase.forTesting(NativeDatabase.memory());
  await tempDb.customSelect('SELECT 1 FROM goals LIMIT 0').get();
  final rows = await tempDb.customSelect('''
    SELECT sql FROM sqlite_master
    WHERE sql IS NOT NULL AND name NOT LIKE 'sqlite_%'
      AND tbl_name NOT IN ('weekly_reviews', 'focus_sessions')
    ORDER BY CASE type WHEN 'table' THEN 0 ELSE 1 END
  ''').get();
  await tempDb.close();
  return [for (final row in rows) row.read<String>('sql')];
}

void main() {
  test('schema 32 adds weekly reviews and keeps goals', () async {
    final oldSql = await _schema31Sql();
    expect(oldSql.any((sql) => sql.contains('"weekly_reviews"')), isFalse);

    final db = AppDatabase.forTesting(
      NativeDatabase.memory(
        setup: (raw) {
          for (final sql in oldSql) {
            raw.execute(sql);
          }
          raw.execute(
            "INSERT INTO goals (id, remote_id, title, sort_order, is_archived, "
            "sync_status, created_at, updated_at, version) VALUES ('g', 'g', "
            "'Learn', 0, 0, 'local_only', 1, 1, 1)",
          );
          raw.execute('PRAGMA user_version = 31');
        },
      ),
    );
    addTearDown(db.close);

    expect(await db.select(db.goals).get(), hasLength(1));
    expect(await db.select(db.weeklyReviews).get(), isEmpty);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 33);
  });
}
