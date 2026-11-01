import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import 'database_enums.dart';
import 'type_converters/calendar_day_converter.dart';

export 'type_converters/calendar_day_converter.dart';

part 'app_database.g.dart';
part 'database_connection.dart';
part 'tables/prayer_tables.dart';
part 'tables/tracker_tables.dart';
part 'tables/dua_tables.dart';
part 'tables/reminder_tables.dart';
part 'tables/kaza_tables.dart';
part 'tables/settings_tables.dart';
part 'tables/intelligence_tables.dart';
part 'tables/sync_tables.dart';
part 'tables/day_planner_tables.dart';
part 'tables/goal_tables.dart';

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
    ReminderCategories,
    KazaTrackers,
    KazaLogs,
    AppSettings,
    PrayerTimeCaches,
    TrackerActionEvents,
    HomeRecommendationEvents,
    HabitInsightCache,
    SmartReminderEvents,
    SyncOutbox,
    SyncMetadata,
    SyncConflicts,
    LifeCategories,
    PlanBlocks,
    BlockDayStatuses,
    Goals,
    GoalMilestones,
    PlanTasks,
    WeeklyReviews,
    FocusSessions,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 33;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createAll();
      await _createStatsIndexes();
      await _createIntelligenceIndexes();
      await _createGunahLogUniqueIndex();
      await _createBlockDayStatusUniqueIndex();
      await _createPlanBlockBuiltinKeyIndex();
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
      if (from < 9) {
        await _addStatsCalendarColumns(migrator, addKazaColumns: from >= 4);
        await _backfillStatsCalendarSnapshots();
        await _createStatsIndexes();
      }
      if (from < 10) {
        await _createStatsIndexes();
      }
      if (from < 11) {
        await migrator.createTable(reminderCategories);
        if (from >= 3) {
          await migrator.addColumn(reminderRules, reminderRules.note);
          await migrator.addColumn(reminderRules, reminderRules.categoryId);
        }
      }
      if (from < 12) {
        await migrator.createTable(prayerTimeCaches);
      }
      if (from < 13) {
        await migrator.drop(prayerTimeCaches);
        await migrator.createTable(prayerTimeCaches);
      }
      if (from < 14) {
        await migrator.addColumn(reminderRules, reminderRules.titleKey);
        await migrator.addColumn(reminderRules, reminderRules.descriptionKey);
        await migrator.addColumn(reminderRules, reminderRules.isCore);
        await migrator.addColumn(reminderRules, reminderRules.canDisable);
        await migrator.addColumn(reminderRules, reminderRules.deliveryMode);
        await migrator.addColumn(reminderRules, reminderRules.prayerName);
        await migrator.addColumn(reminderRules, reminderRules.fixedTimeMinutes);
        await migrator.addColumn(reminderRules, reminderRules.offsetMinutes);
        await migrator.addColumn(reminderRules, reminderRules.repeatDays);
        await migrator.addColumn(reminderRules, reminderRules.snoozePolicy);
        await migrator.addColumn(reminderRules, reminderRules.vibrationEnabled);
        await migrator.addColumn(reminderRules, reminderRules.soundKey);

        // Migrate existing data to new fields
        await customStatement('''
          UPDATE reminder_rules SET
            prayer_name = anchor_prayer,
            offset_minutes = anchor_offset,
            repeat_days = days_of_week,
            fixed_time_minutes = CASE
              WHEN hour IS NOT NULL AND minute IS NOT NULL
              THEN (hour * 60) + minute
              ELSE NULL
            END,
            schedule_type = CASE
              WHEN schedule_type = 'before_prayer' THEN 'before_prayer_start'
              WHEN schedule_type = 'after_prayer' THEN 'after_prayer_start'
              ELSE schedule_type
            END
        ''');
      }
      if (from < 15) {
        await _createIntelligenceTablesIfMissing(migrator);
        await _createIntelligenceIndexes();
      }
      if (from < 16) {
        await _createSyncFoundationTablesIfMissing(migrator);
        await _addSyncFoundationColumns();
        await _backfillSyncFoundationRows();
      }
      if (from < 17) {
        await migrator.createTable(syncConflicts);
      }
      if (from < 18) {
        if (await _tableExists('gunah_logs')) {
          await migrator.addColumn(gunahLogs, gunahLogs.reflectionType);
          await migrator.addColumn(gunahLogs, gunahLogs.mood);
          await migrator.addColumn(gunahLogs, gunahLogs.shortNote);
          await migrator.addColumn(gunahLogs, gunahLogs.tomorrowIntention);
          await migrator.addColumn(gunahLogs, gunahLogs.mistakeType);
          await migrator.addColumn(gunahLogs, gunahLogs.mistakeText);
          await migrator.addColumn(gunahLogs, gunahLogs.correctionActionType);
          await migrator.addColumn(gunahLogs, gunahLogs.correctionActionText);
          await migrator.addColumn(gunahLogs, gunahLogs.correctionStatus);
          await migrator.addColumn(gunahLogs, gunahLogs.correctionTarget);
          await migrator.addColumn(
            gunahLogs,
            gunahLogs.correctionCompletedCount,
          );
          await migrator.addColumn(gunahLogs, gunahLogs.correctionCompletedAt);
          await migrator.addColumn(gunahLogs, gunahLogs.triggerReason);
          await migrator.addColumn(gunahLogs, gunahLogs.preventionPlan);
          await migrator.addColumn(gunahLogs, gunahLogs.extraPrivateNote);
        } else {
          await migrator.createTable(gunahLogs);
        }
      }
      if (from < 19) {
        if (await _tableExists('dua_entries') &&
            !await _columnExists('dua_entries', 'metadata_json')) {
          await migrator.addColumn(duaEntries, duaEntries.metadataJson);
        }
      }
      if (from < 21) {
        if (await _tableExists('reminder_rules') &&
            !await _columnExists('reminder_rules', 'mission_type')) {
          await migrator.addColumn(reminderRules, reminderRules.missionType);
          await migrator.addColumn(reminderRules, reminderRules.missionTarget);
          await migrator.addColumn(
            reminderRules,
            reminderRules.missionDhikrText,
          );
        }
      }
      if (from < 22) {
        if (await _tableExists('tracker_items') &&
            !await _columnExists('tracker_items', 'session_target')) {
          await migrator.addColumn(trackerItems, trackerItems.sessionTarget);
        }
      }
      if (from < 23) {
        if (await _tableExists('dhikr_logs') &&
            !await _columnExists('dhikr_logs', 'session_counts_json')) {
          await migrator.addColumn(dhikrLogs, dhikrLogs.sessionCountsJson);
        }
      }
      if (from < 24) {
        if (await _tableExists('reading_logs') &&
            !await _columnExists('reading_logs', 'session_values_json')) {
          await migrator.addColumn(readingLogs, readingLogs.sessionValuesJson);
        }
      }
      if (from < 25) {
        if (await _tableExists('dua_categories')) {
          if (await _columnExists('dua_categories', 'name') &&
              !await _columnExists('dua_categories', 'name_en')) {
            await customStatement(
              'ALTER TABLE dua_categories RENAME COLUMN name TO name_en',
            );
          }
          if (await _columnExists('dua_categories', 'description') &&
              !await _columnExists('dua_categories', 'description_en')) {
            await customStatement(
              'ALTER TABLE dua_categories RENAME COLUMN description TO description_en',
            );
          }
          if (!await _columnExists('dua_categories', 'name_bn')) {
            await customStatement(
              'ALTER TABLE dua_categories ADD COLUMN name_bn TEXT',
            );
          }
          if (!await _columnExists('dua_categories', 'description_bn')) {
            await customStatement(
              'ALTER TABLE dua_categories ADD COLUMN description_bn TEXT',
            );
          }
          await _backfillDuaCategoryBanglaFields();
        }
      }
      if (from < 26) {
        final hasCategories = await _tableExists('dua_categories');
        final hasEntries = await _tableExists('dua_entries');

        if (hasCategories && hasEntries) {
          await transaction(() async {
            // 1. Ensure canonical destination category exists.
            await customStatement('''
              INSERT INTO dua_categories (
                id, name_en, name_bn, description_en, description_bn, 
                icon_key, color_token, sort_order, created_at, updated_at
              ) VALUES (
                'dua_category_masnun_daily',
                'Daily Duas',
                'দৈনন্দিন দোয়া',
                'General daily supplications.',
                'প্রাত্যহিক জীবনের বিভিন্ন সাধারণ দোয়াসমূহ।',
                'today',
                'dua',
                17,
                strftime('%s', 'now'),
                strftime('%s', 'now')
              )
              ON CONFLICT(id) DO UPDATE SET
                name_bn = excluded.name_bn,
                description_bn = excluded.description_bn;
            ''');

            // 2. Update affected dua_entries.category_id values
            await customStatement('''
              UPDATE dua_entries
              SET category_id = 'dua_category_masnun_daily'
              WHERE category_id = 'dua_category_masnun_প্রতিদিনের';
            ''');

            // 3. Delete the obsolete category row safely.
            await customStatement('''
              DELETE FROM dua_categories
              WHERE id = 'dua_category_masnun_প্রতিদিনের';
            ''');
          });
        } else if (hasCategories) {
          // Safe to ensure or clean category rows only.
          await transaction(() async {
            await customStatement('''
              INSERT INTO dua_categories (
                id, name_en, name_bn, description_en, description_bn, 
                icon_key, color_token, sort_order, created_at, updated_at
              ) VALUES (
                'dua_category_masnun_daily',
                'Daily Duas',
                'দৈনন্দিন দোয়া',
                'General daily supplications.',
                'প্রাত্যহিক জীবনের বিভিন্ন সাধারণ দোয়াসমূহ।',
                'today',
                'dua',
                17,
                strftime('%s', 'now'),
                strftime('%s', 'now')
              )
              ON CONFLICT(id) DO UPDATE SET
                name_bn = excluded.name_bn,
                description_bn = excluded.description_bn;
            ''');

            await customStatement('''
              DELETE FROM dua_categories
              WHERE id = 'dua_category_masnun_প্রতিদিনের';
            ''');
          });
        } else {
          // Do not mutate entry category IDs since there's no dua_categories table.
        }
      }
      if (from < 27) {
        await _migrateHistoryCalendarDays(migrator);
      }
      if (from < 28) {
        await _allowSeveralSelfCorrectionsPerDay(migrator);
      }
      if (from < 29) {
        await migrator.createTable(lifeCategories);
        await migrator.createTable(planBlocks);
        await migrator.createTable(blockDayStatuses);
        await _createBlockDayStatusUniqueIndex();
      }
      if (from >= 29 && from < 30) {
        // Tables made by the step above already have the column.
        await migrator.addColumn(planBlocks, planBlocks.builtinKey);
      }
      if (from < 30) {
        await _createPlanBlockBuiltinKeyIndex();
      }
      if (from < 31) {
        // Planner phase 2: goals, milestones, tasks.
        await migrator.createTable(goals);
        await migrator.createTable(goalMilestones);
        await migrator.createTable(planTasks);
      }
      if (from < 32) {
        // Planner phase 2c: weekly reviews.
        await migrator.createTable(weeklyReviews);
      }
      if (from < 33) {
        // Phase 3a: focus sessions.
        await migrator.createTable(focusSessions);
      }
    },
  );

  /// Schema 28: gunah_logs had UNIQUE(tracker_item_id, log_date), so a
  /// self-correction overwrote that day's reflection of the same item. The
  /// table is rebuilt without it (all rows and columns are kept) and a
  /// partial unique index keeps one daily reflection per item and day.
  Future<void> _allowSeveralSelfCorrectionsPerDay(Migrator migrator) async {
    if (!await _tableExists('gunah_logs')) return;
    await migrator.alterTable(TableMigration(gunahLogs));
    await _createStatsIndexes(skipMissingTables: true);
    await _createGunahLogUniqueIndex();
  }

  /// Schema 29: one status row per day-planner block and day.
  Future<void> _createBlockDayStatusUniqueIndex() async {
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS uq_block_day_statuses_block_day '
      'ON block_day_statuses (block_id, day)',
    );
  }

  /// Schema 30: one live change per built-in routine time.
  Future<void> _createPlanBlockBuiltinKeyIndex() async {
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS uq_plan_blocks_builtin_key '
      'ON plan_blocks (builtin_key) '
      'WHERE builtin_key IS NOT NULL AND deleted_at IS NULL',
    );
  }

  Future<void> _createGunahLogUniqueIndex() async {
    if (!await _tableExists('gunah_logs')) return;
    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS uq_gunah_logs_item_day_type
      ON gunah_logs(tracker_item_id, log_date, reflection_type)
      WHERE reflection_type <> 'self_correction'
    ''');
  }

  Future<void> _migrateHistoryCalendarDays(Migrator migrator) async {
    const migrations =
        <
          ({
            String tableName,
            String dateColumn,
            String identityColumn,
            String progressOrder,
          })
        >[
          (
            tableName: 'daily_amal_logs',
            dateColumn: 'log_date',
            identityColumn: 'tracker_item_id',
            progressOrder: 'is_completed DESC, completed_value DESC',
          ),
          (
            tableName: 'dhikr_logs',
            dateColumn: 'log_date',
            identityColumn: 'tracker_item_id',
            progressOrder: 'completed_count DESC, session_count DESC',
          ),
          (
            tableName: 'reading_logs',
            dateColumn: 'log_date',
            identityColumn: 'tracker_item_id',
            progressOrder: 'completed_value DESC',
          ),
          (
            tableName: 'gunah_logs',
            dateColumn: 'log_date',
            identityColumn: 'tracker_item_id',
            progressOrder: "(status != 'not_marked') DESC",
          ),
          (
            tableName: 'prayer_logs',
            dateColumn: 'prayer_date',
            identityColumn: 'prayer_name',
            progressOrder: "(fard_status != 'not_marked') DESC",
          ),
          (
            tableName: 'kaza_logs',
            dateColumn: 'log_date',
            identityColumn: 'prayer_name',
            progressOrder: 'count DESC',
          ),
        ];

    final tablesToMigrate = <String>{};
    for (final migration in migrations) {
      if (!await _tableExists(migration.tableName)) continue;

      final storageType = await _columnSqlType(
        migration.tableName,
        migration.dateColumn,
      );
      if (storageType == 'TEXT') continue;
      if (storageType != 'INTEGER') {
        throw StateError(
          'Unsupported ${migration.tableName}.${migration.dateColumn} '
          'storage type: $storageType',
        );
      }

      await _preserveAndResolveCalendarDayCollisions(
        tableName: migration.tableName,
        dateColumn: migration.dateColumn,
        identityColumn: migration.identityColumn,
        progressOrder: migration.progressOrder,
      );
      tablesToMigrate.add(migration.tableName);
    }

    if (tablesToMigrate.contains('daily_amal_logs')) {
      await _migrateCalendarDayColumn(
        migrator,
        dailyAmalLogs,
        dailyAmalLogs.logDate,
        'log_date',
      );
    }
    if (tablesToMigrate.contains('dhikr_logs')) {
      await _migrateCalendarDayColumn(
        migrator,
        dhikrLogs,
        dhikrLogs.logDate,
        'log_date',
      );
    }
    if (tablesToMigrate.contains('reading_logs')) {
      await _migrateCalendarDayColumn(
        migrator,
        readingLogs,
        readingLogs.logDate,
        'log_date',
      );
    }
    if (tablesToMigrate.contains('gunah_logs')) {
      await _migrateCalendarDayColumn(
        migrator,
        gunahLogs,
        gunahLogs.logDate,
        'log_date',
      );
    }
    if (tablesToMigrate.contains('prayer_logs')) {
      await _migrateCalendarDayColumn(
        migrator,
        prayerLogs,
        prayerLogs.prayerDate,
        'prayer_date',
      );
    }
    if (tablesToMigrate.contains('kaza_logs')) {
      await _migrateCalendarDayColumn(
        migrator,
        kazaLogs,
        kazaLogs.logDate,
        'log_date',
      );
    }
    await _createStatsIndexes(skipMissingTables: true);
  }

  Future<void> _migrateCalendarDayColumn(
    Migrator migrator,
    TableInfo<Table, dynamic> table,
    GeneratedColumn<String> column,
    String sqlColumnName,
  ) async {
    if (!await _tableExists(table.actualTableName)) return;

    await migrator.alterTable(
      TableMigration(
        table,
        columnTransformer: {
          column: CustomExpression<String>(
            "strftime('%Y-%m-%d', $sqlColumnName + 43200, 'unixepoch')",
          ),
        },
      ),
    );
  }

  Future<void> _preserveAndResolveCalendarDayCollisions({
    required String tableName,
    required String dateColumn,
    required String identityColumn,
    required String progressOrder,
  }) async {
    final rawBackupTable = '_raw_v26_$tableName';
    await customStatement('''
      CREATE TABLE IF NOT EXISTS $rawBackupTable AS
      SELECT * FROM $tableName
    ''');

    final backupTable = '_time004_${tableName}_collisions';
    final dayExpression =
        "strftime('%Y-%m-%d', $dateColumn + 43200, 'unixepoch')";
    final rankedRows =
        '''
      SELECT
        rowid AS source_rowid,
        $dayExpression AS canonical_day,
        ROW_NUMBER() OVER (
          PARTITION BY $identityColumn, $dayExpression
          ORDER BY
            (deleted_at IS NULL) DESC,
            version DESC,
            $progressOrder,
            updated_at DESC,
            created_at DESC,
            rowid DESC
        ) AS collision_rank
      FROM $tableName
    ''';

    final collisionCount = await customSelect('''
      SELECT COUNT(*) AS collision_count
      FROM ($rankedRows)
      WHERE collision_rank > 1
    ''').getSingle();
    if (collisionCount.read<int>('collision_count') == 0) return;

    await customStatement('''
      CREATE TABLE IF NOT EXISTS $backupTable AS
      SELECT source.*, ranked.canonical_day
      FROM $tableName AS source
      JOIN ($rankedRows) AS ranked
        ON ranked.source_rowid = source.rowid
      WHERE ranked.collision_rank > 1
    ''');

    await customStatement('''
      DELETE FROM $tableName
      WHERE rowid IN (
        SELECT source_rowid
        FROM ($rankedRows)
        WHERE collision_rank > 1
      )
    ''');
  }

  Future<String?> _columnSqlType(String tableName, String columnName) async {
    final rows = await customSelect('PRAGMA table_info($tableName)').get();
    for (final row in rows) {
      if (row.read<String>('name') == columnName) {
        return row.read<String>('type').trim().toUpperCase();
      }
    }
    return null;
  }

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

  Future<void> _addStatsCalendarColumns(
    Migrator migrator, {
    required bool addKazaColumns,
  }) async {
    await migrator.addColumn(dailyAmalLogs, dailyAmalLogs.completedValue);
    await migrator.addColumn(dailyAmalLogs, dailyAmalLogs.targetValueSnapshot);
    await migrator.addColumn(dailyAmalLogs, dailyAmalLogs.unitSnapshot);
    await migrator.addColumn(dailyAmalLogs, dailyAmalLogs.trackerTypeSnapshot);
    await migrator.addColumn(dailyAmalLogs, dailyAmalLogs.itemTitleSnapshot);
    await migrator.addColumn(dailyAmalLogs, dailyAmalLogs.categoryNameSnapshot);
    await migrator.addColumn(dailyAmalLogs, dailyAmalLogs.iconKeySnapshot);
    await migrator.addColumn(dailyAmalLogs, dailyAmalLogs.colorTokenSnapshot);
    await migrator.addColumn(dailyAmalLogs, dailyAmalLogs.loggedAt);
    await migrator.addColumn(dailyAmalLogs, dailyAmalLogs.completedAt);

    await migrator.addColumn(dhikrLogs, dhikrLogs.itemTitleSnapshot);
    await migrator.addColumn(dhikrLogs, dhikrLogs.categoryNameSnapshot);
    await migrator.addColumn(dhikrLogs, dhikrLogs.iconKeySnapshot);
    await migrator.addColumn(dhikrLogs, dhikrLogs.colorTokenSnapshot);
    await migrator.addColumn(dhikrLogs, dhikrLogs.unitSnapshot);
    await migrator.addColumn(dhikrLogs, dhikrLogs.trackerTypeSnapshot);
    await migrator.addColumn(dhikrLogs, dhikrLogs.loggedAt);
    await migrator.addColumn(dhikrLogs, dhikrLogs.completedAt);

    await migrator.addColumn(readingLogs, readingLogs.itemTitleSnapshot);
    await migrator.addColumn(readingLogs, readingLogs.categoryNameSnapshot);
    await migrator.addColumn(readingLogs, readingLogs.iconKeySnapshot);
    await migrator.addColumn(readingLogs, readingLogs.colorTokenSnapshot);
    await migrator.addColumn(readingLogs, readingLogs.targetValueSnapshot);
    await migrator.addColumn(readingLogs, readingLogs.unitSnapshot);
    await migrator.addColumn(readingLogs, readingLogs.trackerTypeSnapshot);
    await migrator.addColumn(readingLogs, readingLogs.loggedAt);
    await migrator.addColumn(readingLogs, readingLogs.completedAt);

    await migrator.addColumn(gunahLogs, gunahLogs.itemTitleSnapshot);
    await migrator.addColumn(gunahLogs, gunahLogs.categoryNameSnapshot);
    await migrator.addColumn(gunahLogs, gunahLogs.iconKeySnapshot);
    await migrator.addColumn(gunahLogs, gunahLogs.colorTokenSnapshot);
    await migrator.addColumn(gunahLogs, gunahLogs.trackerTypeSnapshot);
    await migrator.addColumn(gunahLogs, gunahLogs.loggedAt);
    await migrator.addColumn(gunahLogs, gunahLogs.completedAt);

    if (addKazaColumns) {
      await migrator.addColumn(kazaLogs, kazaLogs.loggedAt);
      await migrator.addColumn(kazaLogs, kazaLogs.note);
    }
    await migrator.addColumn(prayerLogs, prayerLogs.loggedAt);
    await migrator.addColumn(prayerLogs, prayerLogs.completedAt);
  }

  Future<void> _backfillStatsCalendarSnapshots() async {
    await _backfillStatsTrackerSnapshots(
      tableName: 'daily_amal_logs',
      targetExpression: 'daily_amal_logs.snapshot_target_value',
      unitExpression: 'daily_amal_logs.snapshot_unit',
      includeTargetValue: true,
      includeUnit: true,
    );
    await customStatement('''
      UPDATE daily_amal_logs
      SET
        completed_value = CASE WHEN is_completed THEN 1.0 ELSE 0.0 END,
        logged_at = COALESCE(logged_at, created_at),
        completed_at = CASE
          WHEN is_completed THEN COALESCE(completed_at, updated_at)
          ELSE completed_at
        END
      WHERE logged_at IS NULL
        OR completed_value IS NULL
        OR (is_completed AND completed_at IS NULL)
    ''');

    await _backfillStatsTrackerSnapshots(
      tableName: 'dhikr_logs',
      unitExpression: 'dhikr_logs.snapshot_unit',
      includeUnit: true,
    );
    await customStatement('''
      UPDATE dhikr_logs
      SET
        logged_at = COALESCE(logged_at, created_at),
        completed_at = CASE
          WHEN target_count IS NOT NULL
            AND target_count > 0
            AND completed_count >= target_count
          THEN COALESCE(completed_at, updated_at)
          ELSE completed_at
        END
      WHERE logged_at IS NULL
        OR (
          target_count IS NOT NULL
          AND target_count > 0
          AND completed_count >= target_count
          AND completed_at IS NULL
        )
    ''');

    await _backfillStatsTrackerSnapshots(
      tableName: 'reading_logs',
      targetExpression: 'reading_logs.target_value',
      unitExpression: 'reading_logs.unit',
      includeTargetValue: true,
      includeUnit: true,
    );
    await customStatement('''
      UPDATE reading_logs
      SET
        logged_at = COALESCE(logged_at, created_at),
        completed_at = CASE
          WHEN target_value IS NOT NULL
            AND target_value > 0
            AND completed_value >= target_value
          THEN COALESCE(completed_at, updated_at)
          ELSE completed_at
        END
      WHERE logged_at IS NULL
        OR (
          target_value IS NOT NULL
          AND target_value > 0
          AND completed_value >= target_value
          AND completed_at IS NULL
        )
    ''');

    await _backfillStatsTrackerSnapshots(tableName: 'gunah_logs');
    await customStatement('''
      UPDATE gunah_logs
      SET
        logged_at = COALESCE(logged_at, created_at),
        completed_at = CASE
          WHEN status != '${GunahStatus.notMarked.value}'
          THEN COALESCE(completed_at, updated_at)
          ELSE completed_at
        END
      WHERE logged_at IS NULL
        OR (status != '${GunahStatus.notMarked.value}' AND completed_at IS NULL)
    ''');

    await customStatement('''
      UPDATE kaza_logs
      SET logged_at = COALESCE(logged_at, created_at)
      WHERE logged_at IS NULL
    ''');
    await customStatement('''
      UPDATE prayer_logs
      SET logged_at = COALESCE(logged_at, created_at)
      WHERE logged_at IS NULL
    ''');
  }

  Future<void> _backfillStatsTrackerSnapshots({
    required String tableName,
    String? targetExpression,
    String? unitExpression,
    bool includeTargetValue = false,
    bool includeUnit = false,
  }) async {
    final targetValueExpression =
        targetExpression ?? '$tableName.snapshot_target_value';
    final unitValueExpression = unitExpression ?? '$tableName.snapshot_unit';
    final assignments = [
      '''
        item_title_snapshot = COALESCE(
          item_title_snapshot,
          snapshot_item_title,
          (
            SELECT items.title
            FROM tracker_items AS items
            WHERE items.id = $tableName.tracker_item_id
          )
        )''',
      '''
        category_name_snapshot = COALESCE(
          category_name_snapshot,
          snapshot_item_category_name,
          (
            SELECT categories.name
            FROM tracker_items AS items
            LEFT JOIN tracker_categories AS categories
              ON categories.id = items.category_id
            WHERE items.id = $tableName.tracker_item_id
          )
        )''',
      '''
        icon_key_snapshot = COALESCE(
          icon_key_snapshot,
          snapshot_item_icon_key,
          (
            SELECT items.icon_key
            FROM tracker_items AS items
            WHERE items.id = $tableName.tracker_item_id
          )
        )''',
      '''
        color_token_snapshot = COALESCE(
          color_token_snapshot,
          snapshot_item_color_token,
          (
            SELECT items.color_token
            FROM tracker_items AS items
            WHERE items.id = $tableName.tracker_item_id
          )
        )''',
      '''
        tracker_type_snapshot = COALESCE(
          tracker_type_snapshot,
          snapshot_tracker_type,
          (
            SELECT items.tracker_type
            FROM tracker_items AS items
            WHERE items.id = $tableName.tracker_item_id
          )
        )''',
    ];
    final whereClauses = [
      'item_title_snapshot IS NULL',
      'category_name_snapshot IS NULL',
      'icon_key_snapshot IS NULL',
      'color_token_snapshot IS NULL',
      'tracker_type_snapshot IS NULL',
    ];

    if (includeTargetValue) {
      assignments.add('''
        target_value_snapshot = COALESCE(
          target_value_snapshot,
          $targetValueExpression,
          (
            SELECT items.target_value
            FROM tracker_items AS items
            WHERE items.id = $tableName.tracker_item_id
          )
        )''');
      whereClauses.add('target_value_snapshot IS NULL');
    }

    if (includeUnit) {
      assignments.add('''
        unit_snapshot = COALESCE(
          unit_snapshot,
          $unitValueExpression,
          (
            SELECT items.unit
            FROM tracker_items AS items
            WHERE items.id = $tableName.tracker_item_id
          )
        )''');
      whereClauses.add('unit_snapshot IS NULL');
    }

    await customStatement('''
      UPDATE $tableName
      SET ${assignments.join(',')}
      WHERE ${whereClauses.join(' OR ')}
    ''');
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

  Future<void> _createSyncFoundationTablesIfMissing(Migrator migrator) async {
    if (!await _tableExists('sync_outbox')) {
      await migrator.createTable(syncOutbox);
    }
    if (!await _tableExists('sync_metadata')) {
      await migrator.createTable(syncMetadata);
    }
  }

  Future<void> _addSyncFoundationColumns() async {
    for (final tableName in _syncFoundationTableNames) {
      if (!await _tableExists(tableName)) continue;

      await _addColumnIfMissing(tableName, 'remote_id', 'TEXT');
      await _addColumnIfMissing(tableName, 'user_id', 'TEXT');
      await _addColumnIfMissing(
        tableName,
        'sync_status',
        "TEXT NOT NULL DEFAULT 'pending'",
      );
      await _addColumnIfMissing(tableName, 'created_at', 'INTEGER');
      await _addColumnIfMissing(tableName, 'updated_at', 'INTEGER');
      await _addColumnIfMissing(tableName, 'deleted_at', 'INTEGER');
      await _addColumnIfMissing(
        tableName,
        'version',
        'INTEGER NOT NULL DEFAULT 1',
      );
      await _addColumnIfMissing(tableName, 'last_synced_at', 'INTEGER');
      await _addColumnIfMissing(tableName, 'source_device_id', 'TEXT');
    }
  }

  Future<void> _backfillSyncFoundationRows() async {
    final now = DateTime.now().toUtc();
    final deviceId = await _getOrCreateMigrationDeviceId(now);

    for (final tableName in _syncFoundationTableNames) {
      if (!await _tableExists(tableName)) continue;

      await _backfillRemoteIds(tableName);
      await customUpdate(
        '''
        UPDATE $tableName
        SET sync_status = ?
        WHERE sync_status IS NULL
          OR TRIM(sync_status) = ''
          OR sync_status IN (
            'local_only',
            'pending_create',
            'pending_update',
            'pending_delete'
          )
        ''',
        variables: [Variable<String>(SyncStatus.pending.value)],
      );
      await customUpdate(
        '''
        UPDATE $tableName
        SET created_at = ?
        WHERE created_at IS NULL
        ''',
        variables: [Variable<DateTime>(now)],
      );
      await customUpdate(
        '''
        UPDATE $tableName
        SET updated_at = ?
        WHERE updated_at IS NULL
        ''',
        variables: [Variable<DateTime>(now)],
      );
      await customUpdate('''
        UPDATE $tableName
        SET version = 1
        WHERE version IS NULL OR version < 1
        ''');
      await customUpdate(
        '''
        UPDATE $tableName
        SET source_device_id = ?
        WHERE source_device_id IS NULL OR TRIM(source_device_id) = ''
        ''',
        variables: [Variable<String>(deviceId)],
      );
    }
  }

  Future<String> _getOrCreateMigrationDeviceId(DateTime now) async {
    if (!await _tableExists('sync_metadata')) {
      return const Uuid().v4();
    }

    final existing = await customSelect(
      '''
      SELECT value FROM sync_metadata
      WHERE key = ?
      LIMIT 1
      ''',
      variables: const [Variable<String>(SyncMetadataKeys.deviceId)],
    ).getSingleOrNull();
    final existingValue = existing?.readNullable<String>('value');
    if (existingValue != null && existingValue.trim().isNotEmpty) {
      return existingValue;
    }

    final deviceId = const Uuid().v4();
    await customUpdate(
      '''
      INSERT OR REPLACE INTO sync_metadata (key, value, updated_at)
      VALUES (?, ?, ?)
      ''',
      variables: [
        const Variable<String>(SyncMetadataKeys.deviceId),
        Variable<String>(deviceId),
        Variable<DateTime>(now),
      ],
    );
    return deviceId;
  }

  Future<void> _backfillRemoteIds(String tableName) async {
    final rows = await customSelect('''
      SELECT rowid
      FROM $tableName
      WHERE remote_id IS NULL OR TRIM(remote_id) = ''
    ''').get();

    for (final row in rows) {
      await customUpdate(
        '''
        UPDATE $tableName
        SET remote_id = ?
        WHERE rowid = ?
        ''',
        variables: [
          Variable<String>(const Uuid().v4()),
          Variable<int>(row.read<int>('rowid')),
        ],
      );
    }
  }

  Future<void> _addColumnIfMissing(
    String tableName,
    String columnName,
    String definition,
  ) async {
    if (await _columnExists(tableName, columnName)) return;
    await customStatement(
      'ALTER TABLE $tableName ADD COLUMN $columnName $definition',
    );
  }

  Future<void> _createStatsIndexes({bool skipMissingTables = false}) async {
    const statements = [
      'CREATE INDEX IF NOT EXISTS idx_prayer_logs_prayer_date ON prayer_logs(prayer_date)',
      'CREATE INDEX IF NOT EXISTS idx_prayer_logs_prayer_date_name ON prayer_logs(prayer_date, prayer_name)',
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
      'CREATE INDEX IF NOT EXISTS idx_kaza_logs_prayer_date ON kaza_logs(prayer_name, log_date)',
      'CREATE INDEX IF NOT EXISTS idx_tracker_items_section_archived ON tracker_items(section, is_archived)',
      'CREATE INDEX IF NOT EXISTS idx_tracker_categories_section_archived ON tracker_categories(section, is_archived)',
    ];

    for (final statement in statements) {
      if (skipMissingTables) {
        final tableMatch = RegExp(
          r'\bON\s+([A-Za-z0-9_]+)\s*\(',
          caseSensitive: false,
        ).firstMatch(statement);
        final tableName = tableMatch?.group(1);
        if (tableName != null && !await _tableExists(tableName)) {
          continue;
        }
      }
      await customStatement(statement);
    }
  }

  Future<void> _createIntelligenceIndexes() async {
    const statements = [
      'CREATE INDEX IF NOT EXISTS idx_tracker_action_events_action_date ON tracker_action_events(action_date)',
      'CREATE INDEX IF NOT EXISTS idx_tracker_action_events_action_at ON tracker_action_events(action_at)',
      'CREATE INDEX IF NOT EXISTS idx_tracker_action_events_item ON tracker_action_events(item_type, item_id)',
      'CREATE INDEX IF NOT EXISTS idx_tracker_action_events_item_action_at ON tracker_action_events(item_type, item_id, action_at)',
      'CREATE INDEX IF NOT EXISTS idx_tracker_action_events_action_type ON tracker_action_events(action_type)',
      'CREATE INDEX IF NOT EXISTS idx_tracker_action_events_related_prayer ON tracker_action_events(related_prayer)',
      'CREATE INDEX IF NOT EXISTS idx_tracker_action_events_routine_slot ON tracker_action_events(routine_slot)',
      'CREATE INDEX IF NOT EXISTS idx_tracker_action_events_source ON tracker_action_events(source)',
      'CREATE INDEX IF NOT EXISTS idx_tracker_action_events_user_id ON tracker_action_events(user_id)',
      'CREATE INDEX IF NOT EXISTS idx_home_recommendation_events_shown_date ON home_recommendation_events(shown_date)',
      'CREATE INDEX IF NOT EXISTS idx_home_recommendation_events_shown_at ON home_recommendation_events(shown_at)',
      'CREATE INDEX IF NOT EXISTS idx_home_recommendation_events_recommendation_type ON home_recommendation_events(recommendation_type)',
      'CREATE INDEX IF NOT EXISTS idx_home_recommendation_events_reason_code ON home_recommendation_events(reason_code)',
      'CREATE INDEX IF NOT EXISTS idx_home_recommendation_events_target ON home_recommendation_events(target_type, target_id)',
      'CREATE INDEX IF NOT EXISTS idx_home_recommendation_events_tapped_at ON home_recommendation_events(tapped_at)',
      'CREATE INDEX IF NOT EXISTS idx_home_recommendation_events_completed_after_at ON home_recommendation_events(completed_after_at)',
      'CREATE INDEX IF NOT EXISTS idx_home_recommendation_events_user_id ON home_recommendation_events(user_id)',
      'CREATE INDEX IF NOT EXISTS idx_habit_insight_cache_calculated_for_date ON habit_insight_cache(calculated_for_date)',
      'CREATE INDEX IF NOT EXISTS idx_habit_insight_cache_insight_type ON habit_insight_cache(insight_type)',
      'CREATE INDEX IF NOT EXISTS idx_habit_insight_cache_target ON habit_insight_cache(target_type, target_id)',
      'CREATE INDEX IF NOT EXISTS idx_habit_insight_cache_window ON habit_insight_cache(window)',
      'CREATE INDEX IF NOT EXISTS idx_habit_insight_cache_related_prayer ON habit_insight_cache(related_prayer)',
      'CREATE INDEX IF NOT EXISTS idx_habit_insight_cache_routine_slot ON habit_insight_cache(routine_slot)',
      'CREATE INDEX IF NOT EXISTS idx_habit_insight_cache_expires_at ON habit_insight_cache(expires_at)',
      'CREATE INDEX IF NOT EXISTS idx_habit_insight_cache_user_id ON habit_insight_cache(user_id)',
      'CREATE INDEX IF NOT EXISTS idx_smart_reminder_events_scheduled_for ON smart_reminder_events(scheduled_for)',
      'CREATE INDEX IF NOT EXISTS idx_smart_reminder_events_fired_at ON smart_reminder_events(fired_at)',
      'CREATE INDEX IF NOT EXISTS idx_smart_reminder_events_target ON smart_reminder_events(target_type, target_id)',
      'CREATE INDEX IF NOT EXISTS idx_smart_reminder_events_reminder_type ON smart_reminder_events(reminder_type)',
      'CREATE INDEX IF NOT EXISTS idx_smart_reminder_events_action_taken ON smart_reminder_events(action_taken)',
      'CREATE INDEX IF NOT EXISTS idx_smart_reminder_events_related_prayer ON smart_reminder_events(related_prayer)',
      'CREATE INDEX IF NOT EXISTS idx_smart_reminder_events_routine_slot ON smart_reminder_events(routine_slot)',
      'CREATE INDEX IF NOT EXISTS idx_smart_reminder_events_completed_after_at ON smart_reminder_events(completed_after_at)',
      'CREATE INDEX IF NOT EXISTS idx_smart_reminder_events_user_id ON smart_reminder_events(user_id)',
    ];

    for (final statement in statements) {
      await customStatement(statement);
    }
  }

  Future<void> _createIntelligenceTablesIfMissing(Migrator migrator) async {
    if (!await _tableExists('tracker_action_events')) {
      await migrator.createTable(trackerActionEvents);
    }
    if (!await _tableExists('home_recommendation_events')) {
      await migrator.createTable(homeRecommendationEvents);
    }
    if (!await _tableExists('habit_insight_cache')) {
      await migrator.createTable(habitInsightCache);
    }
    if (!await _tableExists('smart_reminder_events')) {
      await migrator.createTable(smartReminderEvents);
    }
  }

  Future<bool> _tableExists(String tableName) async {
    final row = await customSelect(
      '''
      SELECT 1
      FROM sqlite_master
      WHERE type = 'table' AND name = ?
      LIMIT 1
      ''',
      variables: [Variable<String>(tableName)],
    ).getSingleOrNull();
    return row != null;
  }

  Future<bool> _columnExists(String tableName, String columnName) async {
    final rows = await customSelect('PRAGMA table_info($tableName)').get();
    return rows.any((row) => row.read<String>('name') == columnName);
  }

  Future<void> _backfillDuaCategoryBanglaFields() async {
    final statements = [
      "UPDATE dua_categories SET name_bn = 'কুরআনিক দোয়া', description_bn = 'কুরআন থেকে সরাসরি সংগৃহীত দোয়াসমূহ।' WHERE id = 'dua_category_quranic';",
      "UPDATE dua_categories SET name_bn = 'কুরআনিক মেসেজ', description_bn = 'কুরআন থেকে বিভিন্ন মেসেজ ও নির্দেশনা।' WHERE id = 'dua_category_quranic_message';",
      "UPDATE dua_categories SET name_bn = 'শায়খ আহমাদুল্লাহর দোয়া', description_bn = 'শায়খ আহমাদুল্লাহর সংকলিত দোয়াসমূহ।' WHERE id = 'dua_category_ahmadullah';",
      "UPDATE dua_categories SET name_bn = 'ঘুম ও জাগরণ', description_bn = 'ঘুমানোর এবং ঘুম থেকে ওঠার দোয়াসমূহ।' WHERE id = 'dua_category_masnun_sleep';",
      "UPDATE dua_categories SET name_bn = 'সকাল ও সন্ধ্যা', description_bn = 'সকাল ও সন্ধ্যার দোয়াসমূহ।' WHERE id = 'dua_category_masnun_morning_evening';",
      "UPDATE dua_categories SET name_bn = 'সালাত ও আযান', description_bn = 'নামাজ ও আযানের সাথে সম্পর্কিত দোয়াসমূহ।' WHERE id = 'dua_category_masnun_salah';",
      "UPDATE dua_categories SET name_bn = 'শৌচাগার', description_bn = 'শৌচাগারে প্রবেশ ও বের হওয়ার দোয়াসমূহ।' WHERE id = 'dua_category_masnun_toilet';",
      "UPDATE dua_categories SET name_bn = 'মসজিদ ও বাসা', description_bn = 'মসজিদ এবং বাসায় প্রবেশ ও বের হওয়ার দোয়াসমূহ।' WHERE id = 'dua_category_masnun_mosque_home';",
      "UPDATE dua_categories SET name_bn = 'খাদ্য ও পানীয়', description_bn = 'খাবার খাওয়া ও পানি পানের দোয়াসমূহ।' WHERE id = 'dua_category_masnun_food';",
      "UPDATE dua_categories SET name_bn = 'সফর ও ভ্রমণ', description_bn = 'সফর ও ভ্রমণের দোয়াসমূহ।' WHERE id = 'dua_category_masnun_travel';",
      "UPDATE dua_categories SET name_bn = 'সামাজিক ও অন্যান্য', description_bn = 'সামাজিক মেলামেশা ও অন্যান্য দোয়াসমূহ।' WHERE id = 'dua_category_masnun_social';",
      "UPDATE dua_categories SET name_bn = 'প্রকৃতি ও নিরাপত্তা', description_bn = 'আবহাওয়া, প্রকৃতি ও আশ্রয় প্রার্থনার দোয়াসমূহ।' WHERE id = 'dua_category_masnun_nature_protection';",
      "UPDATE dua_categories SET name_bn = 'অসুস্থতা ও বিপদ', description_bn = 'অসুস্থতা, ব্যথা ও বিপদের দোয়াসমূহ।' WHERE id = 'dua_category_masnun_sickness';",
    ];
    for (final statement in statements) {
      await customStatement(statement);
    }
  }

  static const _syncFoundationTableNames = [
    'prayer_logs',
    'tracker_categories',
    'tracker_items',
    'daily_amal_logs',
    'dhikr_logs',
    'reading_logs',
    'gunah_logs',
    'kaza_trackers',
    'kaza_logs',
    'reminder_categories',
    'reminder_rules',
    'dua_user_states',
    'app_settings',
    'tracker_action_events',
    'home_recommendation_events',
    'habit_insight_cache',
    'smart_reminder_events',
  ];
}
