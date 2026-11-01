import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';

/// Every CREATE statement of the current schema except the schema 31 goal
/// tables, i.e. a schema 30 database.
Future<List<String>> _schema30Sql() async {
  final tempDb = AppDatabase.forTesting(NativeDatabase.memory());
  await tempDb.customSelect('SELECT 1 FROM plan_blocks LIMIT 0').get();
  final rows = await tempDb.customSelect('''
    SELECT sql FROM sqlite_master
    WHERE sql IS NOT NULL AND name NOT LIKE 'sqlite_%'
      AND tbl_name NOT IN ('goals', 'goal_milestones', 'plan_tasks', 'weekly_reviews', 'focus_sessions')
    ORDER BY CASE type WHEN 'table' THEN 0 ELSE 1 END
  ''').get();
  await tempDb.close();
  return [for (final row in rows) row.read<String>('sql')];
}

void main() {
  test('schema 31 adds goals, milestones and tasks', () async {
    final oldSql = await _schema30Sql();
    expect(oldSql.any((sql) => sql.contains('"goals"')), isFalse);

    final db = AppDatabase.forTesting(
      NativeDatabase.memory(
        setup: (raw) {
          for (final sql in oldSql) {
            raw.execute(sql);
          }
          raw.execute(
            "INSERT INTO plan_blocks (id, remote_id, title, category, "
            "start_anchor, start_minutes, end_anchor, end_minutes, "
            "sync_status, created_at, updated_at) VALUES ('b', 'b', 'Study', "
            "'study', 'fixed', 480, 'fixed', 540, 'synced', 1, 1)",
          );
          raw.execute('PRAGMA user_version = 30');
        },
      ),
    );
    addTearDown(db.close);

    expect(await db.select(db.planBlocks).get(), hasLength(1));
    expect(await db.select(db.goals).get(), isEmpty);
    expect(await db.select(db.goalMilestones).get(), isEmpty);
    expect(await db.select(db.planTasks).get(), isEmpty);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 33);
  });
}
