import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';

void main() {
  test(
    'schema 29 adds the day planner tables and the block-day index',
    () async {
      final db = AppDatabase.forTesting(
        NativeDatabase.memory(
          setup: (raw) => raw.execute('PRAGMA user_version = 28'),
        ),
      );
      addTearDown(db.close);

      final names =
          (await db
                  .customSelect(
                    "SELECT name FROM sqlite_master WHERE name IN "
                    "('life_categories', 'plan_blocks', 'block_day_statuses', "
                    "'uq_block_day_statuses_block_day')",
                  )
                  .get())
              .map((row) => row.read<String>('name'))
              .toSet();
      expect(names, {
        'life_categories',
        'plan_blocks',
        'block_day_statuses',
        'uq_block_day_statuses_block_day',
      });
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), 30);
    },
  );
}
