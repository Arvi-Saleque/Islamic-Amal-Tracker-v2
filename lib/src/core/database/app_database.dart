import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'database_enums.dart';

part 'app_database.g.dart';
part 'database_connection.dart';
part 'tables/prayer_tables.dart';
part 'tables/tracker_tables.dart';
part 'tables/dua_tables.dart';
part 'tables/reminder_tables.dart';
part 'tables/kaza_tables.dart';
part 'tables/settings_tables.dart';

@DriftDatabase(
  tables: [
    PrayerDefinitions,
    PrayerLogs,
    TrackerCategories,
    TrackerItems,
    DailyAmalLogs,
    DhikrLogs,
    ReadingLogs,
    GunahLogs,
    DuaCategories,
    DuaEntries,
    DuaUserStates,
    ReminderRules,
    KazaTrackers,
    KazaLogs,
    AppSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 8;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createAll();
      await _createStatsIndexes();
    },
    onUpgrade: (migrator, from, to) async {
      if (from < 2) {
        await migrator.createTable(duaCategories);
        await migrator.createTable(duaEntries);
        await migrator.createTable(duaUserStates);
      }
      if (from < 3) {
        await migrator.createTable(reminderRules);
      }
      if (from < 4) {
        await migrator.createTable(kazaTrackers);
        await migrator.createTable(kazaLogs);
      }
      if (from < 5) {
        await migrator.createTable(appSettings);
      }
      if (from < 6) {
        await migrator.addColumn(reminderRules, reminderRules.anchorPrayer);
        await migrator.addColumn(reminderRules, reminderRules.anchorOffset);
      }
      if (from < 7) {
        await migrator.addColumn(trackerItems, trackerItems.routineSlot);
      }
      if (from < 8) {
        await _addTrackerLogSnapshotColumns(migrator);
        await _backfillTrackerLogSnapshots();
        await _createStatsIndexes();
      }
    },
  );

  Future<void> _addTrackerLogSnapshotColumns(Migrator migrator) async {
    await migrator.addColumn(dailyAmalLogs, dailyAmalLogs.snapshotItemTitle);
    await migrator.addColumn(
      dailyAmalLogs,
      dailyAmalLogs.snapshotItemDescription,
    );
    await migrator.addColumn(
      dailyAmalLogs,
      dailyAmalLogs.snapshotItemCategoryId,
    );
    await migrator.addColumn(
      dailyAmalLogs,
      dailyAmalLogs.snapshotItemCategoryName,
    );
    await migrator.addColumn(
      dailyAmalLogs,
      dailyAmalLogs.snapshotCategoryIconKey,
    );
    await migrator.addColumn(
      dailyAmalLogs,
      dailyAmalLogs.snapshotCategoryColorToken,
    );
    await migrator.addColumn(dailyAmalLogs, dailyAmalLogs.snapshotTrackerType);
    await migrator.addColumn(dailyAmalLogs, dailyAmalLogs.snapshotTargetValue);
    await migrator.addColumn(dailyAmalLogs, dailyAmalLogs.snapshotUnit);
    await migrator.addColumn(dailyAmalLogs, dailyAmalLogs.snapshotItemIconKey);
    await migrator.addColumn(
      dailyAmalLogs,
      dailyAmalLogs.snapshotItemColorToken,
    );

    await migrator.addColumn(dhikrLogs, dhikrLogs.snapshotItemTitle);
    await migrator.addColumn(dhikrLogs, dhikrLogs.snapshotItemDescription);
    await migrator.addColumn(dhikrLogs, dhikrLogs.snapshotItemCategoryId);
    await migrator.addColumn(dhikrLogs, dhikrLogs.snapshotItemCategoryName);
    await migrator.addColumn(dhikrLogs, dhikrLogs.snapshotCategoryIconKey);
    await migrator.addColumn(dhikrLogs, dhikrLogs.snapshotCategoryColorToken);
    await migrator.addColumn(dhikrLogs, dhikrLogs.snapshotTrackerType);
    await migrator.addColumn(dhikrLogs, dhikrLogs.snapshotTargetValue);
    await migrator.addColumn(dhikrLogs, dhikrLogs.snapshotUnit);
    await migrator.addColumn(dhikrLogs, dhikrLogs.snapshotItemIconKey);
    await migrator.addColumn(dhikrLogs, dhikrLogs.snapshotItemColorToken);

    await migrator.addColumn(readingLogs, readingLogs.snapshotItemTitle);
    await migrator.addColumn(readingLogs, readingLogs.snapshotItemDescription);
    await migrator.addColumn(readingLogs, readingLogs.snapshotItemCategoryId);
    await migrator.addColumn(readingLogs, readingLogs.snapshotItemCategoryName);
    await migrator.addColumn(readingLogs, readingLogs.snapshotCategoryIconKey);
    await migrator.addColumn(
      readingLogs,
      readingLogs.snapshotCategoryColorToken,
    );
    await migrator.addColumn(readingLogs, readingLogs.snapshotTrackerType);
    await migrator.addColumn(readingLogs, readingLogs.snapshotTargetValue);
    await migrator.addColumn(readingLogs, readingLogs.snapshotUnit);
    await migrator.addColumn(readingLogs, readingLogs.snapshotItemIconKey);
    await migrator.addColumn(readingLogs, readingLogs.snapshotItemColorToken);

    await migrator.addColumn(gunahLogs, gunahLogs.snapshotItemTitle);
    await migrator.addColumn(gunahLogs, gunahLogs.snapshotItemDescription);
    await migrator.addColumn(gunahLogs, gunahLogs.snapshotItemCategoryId);
    await migrator.addColumn(gunahLogs, gunahLogs.snapshotItemCategoryName);
    await migrator.addColumn(gunahLogs, gunahLogs.snapshotCategoryIconKey);
    await migrator.addColumn(gunahLogs, gunahLogs.snapshotCategoryColorToken);
    await migrator.addColumn(gunahLogs, gunahLogs.snapshotTrackerType);
    await migrator.addColumn(gunahLogs, gunahLogs.snapshotTargetValue);
    await migrator.addColumn(gunahLogs, gunahLogs.snapshotUnit);
    await migrator.addColumn(gunahLogs, gunahLogs.snapshotItemIconKey);
    await migrator.addColumn(gunahLogs, gunahLogs.snapshotItemColorToken);
  }

  Future<void> _backfillTrackerLogSnapshots() async {
    await _backfillTrackerLogSnapshot('daily_amal_logs');
    await _backfillTrackerLogSnapshot(
      'dhikr_logs',
      targetExpression: 'CAST(dhikr_logs.target_count AS REAL)',
    );
    await _backfillTrackerLogSnapshot(
      'reading_logs',
      targetExpression: 'reading_logs.target_value',
      unitExpression: 'reading_logs.unit',
    );
    await _backfillTrackerLogSnapshot('gunah_logs');
  }

  Future<void> _backfillTrackerLogSnapshot(
    String tableName, {
    String? targetExpression,
    String? unitExpression,
  }) async {
    final targetValueExpression = targetExpression == null
        ? 'items.target_value'
        : 'COALESCE($targetExpression, items.target_value)';
    final unitValueExpression = unitExpression == null
        ? 'items.unit'
        : 'COALESCE($unitExpression, items.unit)';

    await customStatement('''
      UPDATE $tableName
      SET
        snapshot_item_title = (
          SELECT items.title
          FROM tracker_items AS items
          WHERE items.id = $tableName.tracker_item_id
        ),
        snapshot_item_description = (
          SELECT items.description
          FROM tracker_items AS items
          WHERE items.id = $tableName.tracker_item_id
        ),
        snapshot_item_category_id = (
          SELECT items.category_id
          FROM tracker_items AS items
          WHERE items.id = $tableName.tracker_item_id
        ),
        snapshot_item_category_name = (
          SELECT categories.name
          FROM tracker_items AS items
          LEFT JOIN tracker_categories AS categories
            ON categories.id = items.category_id
          WHERE items.id = $tableName.tracker_item_id
        ),
        snapshot_category_icon_key = (
          SELECT categories.icon_key
          FROM tracker_items AS items
          LEFT JOIN tracker_categories AS categories
            ON categories.id = items.category_id
          WHERE items.id = $tableName.tracker_item_id
        ),
        snapshot_category_color_token = (
          SELECT categories.color_token
          FROM tracker_items AS items
          LEFT JOIN tracker_categories AS categories
            ON categories.id = items.category_id
          WHERE items.id = $tableName.tracker_item_id
        ),
        snapshot_tracker_type = (
          SELECT items.tracker_type
          FROM tracker_items AS items
          WHERE items.id = $tableName.tracker_item_id
        ),
        snapshot_target_value = (
          SELECT $targetValueExpression
          FROM tracker_items AS items
          WHERE items.id = $tableName.tracker_item_id
        ),
        snapshot_unit = (
          SELECT $unitValueExpression
          FROM tracker_items AS items
          WHERE items.id = $tableName.tracker_item_id
        ),
        snapshot_item_icon_key = (
          SELECT items.icon_key
          FROM tracker_items AS items
          WHERE items.id = $tableName.tracker_item_id
        ),
        snapshot_item_color_token = (
          SELECT items.color_token
          FROM tracker_items AS items
          WHERE items.id = $tableName.tracker_item_id
        )
      WHERE snapshot_item_title IS NULL
    ''');
  }

  Future<void> _createStatsIndexes() async {
    const statements = [
      'CREATE INDEX IF NOT EXISTS idx_prayer_logs_prayer_date ON prayer_logs(prayer_date)',
      'CREATE INDEX IF NOT EXISTS idx_prayer_logs_date_state ON prayer_logs(prayer_date, is_archived, deleted_at)',
      'CREATE INDEX IF NOT EXISTS idx_daily_amal_logs_log_date ON daily_amal_logs(log_date)',
      'CREATE INDEX IF NOT EXISTS idx_daily_amal_logs_date_deleted ON daily_amal_logs(log_date, deleted_at)',
      'CREATE INDEX IF NOT EXISTS idx_daily_amal_logs_item_date ON daily_amal_logs(tracker_item_id, log_date)',
      'CREATE INDEX IF NOT EXISTS idx_dhikr_logs_log_date ON dhikr_logs(log_date)',
      'CREATE INDEX IF NOT EXISTS idx_dhikr_logs_date_deleted ON dhikr_logs(log_date, deleted_at)',
      'CREATE INDEX IF NOT EXISTS idx_dhikr_logs_item_date ON dhikr_logs(tracker_item_id, log_date)',
      'CREATE INDEX IF NOT EXISTS idx_reading_logs_log_date ON reading_logs(log_date)',
      'CREATE INDEX IF NOT EXISTS idx_reading_logs_date_deleted ON reading_logs(log_date, deleted_at)',
      'CREATE INDEX IF NOT EXISTS idx_reading_logs_item_date ON reading_logs(tracker_item_id, log_date)',
      'CREATE INDEX IF NOT EXISTS idx_gunah_logs_log_date ON gunah_logs(log_date)',
      'CREATE INDEX IF NOT EXISTS idx_gunah_logs_date_deleted ON gunah_logs(log_date, deleted_at)',
      'CREATE INDEX IF NOT EXISTS idx_gunah_logs_item_date ON gunah_logs(tracker_item_id, log_date)',
      'CREATE INDEX IF NOT EXISTS idx_kaza_logs_log_date ON kaza_logs(log_date)',
      'CREATE INDEX IF NOT EXISTS idx_tracker_items_section_archived ON tracker_items(section, is_archived)',
      'CREATE INDEX IF NOT EXISTS idx_tracker_categories_section_archived ON tracker_categories(section, is_archived)',
    ];

    for (final statement in statements) {
      await customStatement(statement);
    }
  }
}
