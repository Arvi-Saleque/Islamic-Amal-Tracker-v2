import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../src/core/database/app_database.dart';
import '../../../src/core/database/database_enums.dart';
import '../../../src/core/database/database_provider.dart';
import '../../../src/core/sync/sync_metadata_dao.dart';
import '../../restore/domain/bootstrap_restore_models.dart';
import 'bootstrap_restore_table_mapper.dart';
import 'phase7_sync_remote_applier.dart';
import '../domain/sync_pull_models.dart';
import '../../utils/log_sanitizer.dart';

final bootstrapRestoreApplicatorProvider = Provider<BootstrapRestoreApplicator>(
  (ref) {
    final database = ref.watch(appDatabaseProvider);
    return BootstrapRestoreApplicator(
      database: database,
      metadataDao: SyncMetadataDao(database),
      remoteApplier: Phase7SyncRemoteApplier(database),
    );
  },
);

final class BootstrapRestoreApplyResult {
  const BootstrapRestoreApplyResult({
    required this.appliedRowsPerTable,
    required this.failedRowsPerTable,
  });

  final Map<String, int> appliedRowsPerTable;
  final Map<String, int> failedRowsPerTable;
}

class BootstrapRestoreApplicator {
  BootstrapRestoreApplicator({
    required AppDatabase database,
    required SyncMetadataDao metadataDao,
    required Phase7SyncRemoteApplier remoteApplier,
    BootstrapRestoreTableMapper? tableMapper,
    DateTime Function()? clock,
  }) : _database = database,
       _metadataDao = metadataDao,
       _remoteApplier = remoteApplier,
       _tableMapper = tableMapper ?? const BootstrapRestoreTableMapper(),
       _clock = clock ?? (() => DateTime.now());

  final AppDatabase _database;
  final SyncMetadataDao _metadataDao;
  final Phase7SyncRemoteApplier _remoteApplier;
  final BootstrapRestoreTableMapper _tableMapper;
  final DateTime Function() _clock;

  Future<BootstrapRestoreApplyResult> applyBootstrapRestore({
    required BootstrapRestoreResponse response,
    required String userId,
    required String deviceId,
    required bool clearLocalDatabase,
  }) async {
    if (userId.trim().isEmpty) {
      throw ArgumentError.value(userId, 'userId', 'Must not be empty.');
    }
    if (deviceId.trim().isEmpty) {
      throw ArgumentError.value(deviceId, 'deviceId', 'Must not be empty.');
    }

    final appliedRowsPerTable = <String, int>{};
    final failedRowsPerTable = <String, int>{};

    final appliedAt = _clock().toUtc();
    try {
      await _database.transaction(() async {
        if (clearLocalDatabase &&
            !await _hasLocalRowsThatMustSurviveRestore()) {
          await _clearSupportedTables();
        }

        Future<void> applyTable(
          String tableName,
          List<SyncPullChange> Function() getChanges,
        ) async {
          appliedRowsPerTable[tableName] = 0;
          failedRowsPerTable[tableName] = 0;
          try {
            final changes = getChanges();
            if (kDebugMode) {
              print('BOOTSTRAP APPLY: $tableName with ${changes.length} rows.');
            }
            await _remoteApplier.applyChanges(changes, lastSyncedAt: appliedAt);
            if (changes.isNotEmpty) {
              appliedRowsPerTable[tableName] = changes.length;
              await _metadataDao.setValue(
                SyncMetadataKeys.lastBootstrapRestoredTable,
                tableName,
              );
              await _metadataDao.setValue(
                SyncMetadataKeys.lastBootstrapRestoredRowCount,
                '${changes.length}',
              );
            }
          } catch (error, stackTrace) {
            if (kDebugMode) {
              print(
                'Bootstrap restore failed while applying table: $tableName',
              );
              print('original exception runtimeType: ${error.runtimeType}');
              print(
                'original exception message: ${LogSanitizer.sanitizeString(error.toString())}',
              );
              print('original stack trace:\n$stackTrace');
              print('current restore phase: Phase 9');
            }
            failedRowsPerTable[tableName] = -1; // Unknown failure count
            throw BootstrapRestoreApplyException(
              'Restore failed while applying table: $tableName',
              tableName: tableName,
              originalExceptionType: error.runtimeType.toString(),
              originalExceptionMessage: error.toString(),
              cause: error,
              stackTrace: stackTrace,
            );
          }
        }

        // Phase 8 restore is dependency ordered. Tracker items resolve their
        // category by category remoteId after tracker_categories are present.
        await applyTable(
          'app_settings',
          () => _tableMapper.appSettingChanges(
            response.tables.appSettings,
            authenticatedUserId: userId,
            deviceId: deviceId,
          ),
        );
        await applyTable(
          'tracker_categories',
          () => _tableMapper.trackerCategoryChanges(
            response.tables.trackerCategories,
            authenticatedUserId: userId,
            deviceId: deviceId,
          ),
        );
        await applyTable(
          'tracker_items',
          () => _tableMapper.trackerItemChanges(
            response.tables.trackerItems,
            authenticatedUserId: userId,
            deviceId: deviceId,
          ),
        );
        await applyTable(
          'daily_amal_logs',
          () => _tableMapper.dailyAmalLogChanges(
            response.tables.dailyAmalLogs,
            authenticatedUserId: userId,
            deviceId: deviceId,
          ),
        );
        await applyTable(
          'dhikr_items',
          () => _tableMapper.dhikrItemChanges(
            response.tables.dhikrItems,
            authenticatedUserId: userId,
            deviceId: deviceId,
          ),
        );
        await applyTable(
          'dhikr_logs',
          () => _tableMapper.dhikrLogChanges(
            response.tables.dhikrLogs,
            authenticatedUserId: userId,
            deviceId: deviceId,
          ),
        );
        await applyTable(
          'reading_items',
          () => _tableMapper.readingItemChanges(
            response.tables.readingItems,
            authenticatedUserId: userId,
            deviceId: deviceId,
          ),
        );
        await applyTable(
          'reading_logs',
          () => _tableMapper.readingLogChanges(
            response.tables.readingLogs,
            authenticatedUserId: userId,
            deviceId: deviceId,
          ),
        );
        await applyTable(
          'reflection_logs',
          () => _tableMapper.reflectionLogChanges(
            response.tables.reflectionLogs,
            authenticatedUserId: userId,
            deviceId: deviceId,
          ),
        );
        await applyTable(
          'dua_user_states',
          () => _tableMapper.duaUserStateChanges(
            response.tables.duaUserStates,
            authenticatedUserId: userId,
            deviceId: deviceId,
          ),
        );

        // Day planner (schemaVersion 2): categories and blocks before the
        // statuses that point at them.
        for (final (table, rows) in [
          ('life_categories', response.tables.lifeCategories),
          ('plan_blocks', response.tables.planBlocks),
          ('block_day_statuses', response.tables.blockDayStatuses),
          // Goals and tasks (schemaVersion 3): goals before the milestones
          // and tasks that point at them. Same row shape as the planner.
          ('goals', response.tables.goals),
          ('goal_milestones', response.tables.goalMilestones),
          ('plan_tasks', response.tables.planTasks),
          // Weekly reviews (schemaVersion 4, migration 0063).
          ('weekly_reviews', response.tables.weeklyReviews),
          // Focus sessions (schemaVersion 5, migration 0064).
          ('focus_sessions', response.tables.focusSessions),
        ]) {
          await applyTable(
            table,
            () => _tableMapper.plannerChanges(
              table,
              rows,
              authenticatedUserId: userId,
            ),
          );
        }

        await applyTable(
          'reminder_categories',
          () => _tableMapper.reminderCategoryChanges(
            response.tables.reminderCategories,
            authenticatedUserId: userId,
            deviceId: deviceId,
          ),
        );
        await applyTable(
          'reminder_rules',
          () => _tableMapper.reminderRuleChanges(
            response.tables.reminderRules,
            authenticatedUserId: userId,
            deviceId: deviceId,
          ),
        );
        await applyTable(
          'prayer_logs',
          () => _tableMapper.prayerLogChanges(
            response.tables.prayerLogs,
            authenticatedUserId: userId,
            deviceId: deviceId,
          ),
        );
        await applyTable(
          'kaza_trackers',
          () => _tableMapper.kazaTrackerChanges(
            response.tables.kazaTrackers,
            authenticatedUserId: userId,
            deviceId: deviceId,
          ),
        );
        await applyTable(
          'kaza_logs',
          () => _tableMapper.kazaLogChanges(
            response.tables.kazaLogs,
            authenticatedUserId: userId,
            deviceId: deviceId,
          ),
        );

        await _setMetadata(
          'bootstrap_resume_snapshot_cursor',
          response.snapshotCursor,
          appliedAt,
        );
        await _setMetadata(
          'bootstrap_resume_since_cursor',
          response.nextSinceCursor,
          appliedAt,
        );
      });

      return BootstrapRestoreApplyResult(
        appliedRowsPerTable: appliedRowsPerTable,
        failedRowsPerTable: failedRowsPerTable,
      );
    } on BootstrapRestoreApplyException {
      rethrow;
    } on Object catch (error, stackTrace) {
      throw BootstrapRestoreApplyException(
        _restoreFailureMessage(error),
        tableName: 'unknown',
        originalExceptionType: error.runtimeType.toString(),
        originalExceptionMessage: error.toString(),
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _clearSupportedTables() async {
    await _database.delete(_database.focusSessions).go();
    await _database.delete(_database.weeklyReviews).go();
    await _database.delete(_database.planTasks).go();
    await _database.delete(_database.goalMilestones).go();
    await _database.delete(_database.goals).go();
    await _database.delete(_database.blockDayStatuses).go();
    await _database.delete(_database.planBlocks).go();
    await _database.delete(_database.lifeCategories).go();
    await _database.delete(_database.dailyAmalLogs).go();
    await _database.delete(_database.dhikrLogs).go();
    await _database.delete(_database.readingLogs).go();
    await _database.delete(_database.duaUserStates).go();
    await _database.delete(_database.reminderRules).go();
    await _database.delete(_database.reminderCategories).go();
    await _database.delete(_database.trackerItems).go();
    await _database.delete(_database.trackerCategories).go();
    await _database.delete(_database.prayerLogs).go();
    await _database.delete(_database.kazaTrackers).go();
    await _database.delete(_database.kazaLogs).go();
  }

  Future<bool> _hasLocalRowsThatMustSurviveRestore() async {
    for (final query in _restoreClearGuardQueries) {
      final rows = await _database.customSelect(query).get();
      if (rows.isNotEmpty) return true;
    }

    final outboxRows = await _database
        .customSelect(
          "SELECT 1 FROM sync_outbox "
          "WHERE status IN ('pending', 'syncing', 'failed', 'conflict') "
          "AND table_name IN (${_restoreClearGuardOutboxTables.map((table) => "'$table'").join(',')}) "
          'LIMIT 1',
        )
        .get();
    return outboxRows.isNotEmpty;
  }

  Future<void> finalizeBootstrapRestore({
    required String userId,
    required String deviceId,
    required String snapshotCursor,
    required int appSettingsCount,
    required int trackerCategoriesCount,
    required int trackerItemsCount,
    required int dailyAmalLogsCount,
    required int dhikrItemsCount,
    required int dhikrLogsCount,
    required int readingItemsCount,
    required int readingLogsCount,
    required int reflectionLogsCount,
    required int duaUserStatesCount,
    required int prayerLogsCount,
    required int kazaTrackersCount,
    required int kazaLogsCount,
    required int reminderCategoriesCount,
    required int reminderRulesCount,
  }) async {
    final restoredAt = _clock().toUtc();

    await _metadataDao.removeValue('bootstrap_resume_snapshot_cursor');
    await _metadataDao.removeValue('bootstrap_resume_since_cursor');

    await _setMetadata(SyncMetadataKeys.currentUserId, userId, restoredAt);
    await _setMetadata('attached_cloud_user_id', userId, restoredAt);

    final existingDeviceId = await _metadataDao.getValue(
      SyncMetadataKeys.deviceId,
    );
    if (existingDeviceId == null || existingDeviceId.trim().isEmpty) {
      await _setMetadata(SyncMetadataKeys.deviceId, deviceId, restoredAt);
    }

    await _setMetadata(
      SyncMetadataKeys.lastPullCursor,
      snapshotCursor,
      restoredAt,
    );
    await _setMetadata(
      SyncMetadataKeys.lastFullRestoreAt,
      restoredAt.toIso8601String(),
      restoredAt,
    );
    await _setMetadata(
      SyncMetadataKeys.lastBootstrapAppSettingsCount,
      '$appSettingsCount',
      restoredAt,
    );
    await _setMetadata(
      SyncMetadataKeys.lastBootstrapTrackerCategoriesCount,
      '$trackerCategoriesCount',
      restoredAt,
    );
    await _setMetadata(
      SyncMetadataKeys.lastBootstrapTrackerItemsCount,
      '$trackerItemsCount',
      restoredAt,
    );
    await _setMetadata(
      'last_bootstrap_daily_amal_logs_count',
      '$dailyAmalLogsCount',
      restoredAt,
    );
    await _setMetadata(
      'last_bootstrap_dhikr_items_count',
      '$dhikrItemsCount',
      restoredAt,
    );
    await _setMetadata(
      'last_bootstrap_dhikr_logs_count',
      '$dhikrLogsCount',
      restoredAt,
    );
    await _setMetadata(
      'last_bootstrap_reading_items_count',
      '$readingItemsCount',
      restoredAt,
    );
    await _setMetadata(
      'last_bootstrap_reading_logs_count',
      '$readingLogsCount',
      restoredAt,
    );
    await _setMetadata(
      'last_bootstrap_reflection_logs_count',
      '$reflectionLogsCount',
      restoredAt,
    );
    await _setMetadata(
      'last_bootstrap_dua_user_states_count',
      '$duaUserStatesCount',
      restoredAt,
    );
    await _setMetadata(
      'last_bootstrap_prayer_logs_count',
      '$prayerLogsCount',
      restoredAt,
    );
    await _setMetadata(
      'last_bootstrap_kaza_trackers_count',
      '$kazaTrackersCount',
      restoredAt,
    );
    await _setMetadata(
      'last_bootstrap_kaza_logs_count',
      '$kazaLogsCount',
      restoredAt,
    );
    await _setMetadata(
      'last_bootstrap_reminder_categories_count',
      '$reminderCategoriesCount',
      restoredAt,
    );
    await _setMetadata(
      'last_bootstrap_reminder_rules_count',
      '$reminderRulesCount',
      restoredAt,
    );
    await _setMetadata(
      SyncMetadataKeys.lastSyncSuccessAt,
      restoredAt.toIso8601String(),
      restoredAt,
    );
  }

  Future<void> _setMetadata(String key, String? value, DateTime updatedAt) {
    return _database
        .into(_database.syncMetadata)
        .insertOnConflictUpdate(
          SyncMetadataCompanion.insert(
            key: key,
            value: Value(value),
            updatedAt: Value(updatedAt),
          ),
        );
  }
}

String _restoreFailureMessage(Object error) {
  if (error is FormatException && error.message.trim().isNotEmpty) {
    return 'Failed to apply bootstrap restore locally: ${error.message}';
  }
  return 'Failed to apply bootstrap restore locally.';
}

final class BootstrapRestoreApplyException implements Exception {
  const BootstrapRestoreApplyException(
    this.message, {
    this.tableName,
    this.originalExceptionType,
    this.originalExceptionMessage,
    this.cause,
    this.stackTrace,
  });

  final String message;
  final String? tableName;
  final String? originalExceptionType;
  final String? originalExceptionMessage;
  final Object? cause;
  final StackTrace? stackTrace;

  @override
  String toString() => '$runtimeType: $message';
}

const _restoreClearGuardQueries = [
  "SELECT 1 FROM tracker_categories WHERE is_default = 0 AND id NOT LIKE 'seed-%' LIMIT 1",
  "SELECT 1 FROM tracker_items WHERE is_default = 0 AND id NOT LIKE 'seed-%' LIMIT 1",
  'SELECT 1 FROM daily_amal_logs LIMIT 1',
  'SELECT 1 FROM dhikr_logs LIMIT 1',
  'SELECT 1 FROM reading_logs LIMIT 1',
  'SELECT 1 FROM dua_user_states LIMIT 1',
  "SELECT 1 FROM reminder_categories WHERE is_default = 0 AND id NOT LIKE 'seed-%' LIMIT 1",
  'SELECT 1 FROM reminder_rules WHERE is_core = 0 LIMIT 1',
  "SELECT 1 FROM prayer_logs WHERE NOT (sync_status = 'local_only' AND fard_status = 'not_marked' AND jamaat_status = 'not_applicable' AND deleted_at IS NULL) LIMIT 1",
  'SELECT 1 FROM kaza_trackers LIMIT 1',
  'SELECT 1 FROM kaza_logs LIMIT 1',
  'SELECT 1 FROM life_categories LIMIT 1',
  'SELECT 1 FROM plan_blocks LIMIT 1',
  'SELECT 1 FROM block_day_statuses LIMIT 1',
  'SELECT 1 FROM goals LIMIT 1',
  'SELECT 1 FROM goal_milestones LIMIT 1',
  'SELECT 1 FROM plan_tasks LIMIT 1',
  'SELECT 1 FROM weekly_reviews LIMIT 1',
  'SELECT 1 FROM focus_sessions LIMIT 1',
];

const _restoreClearGuardOutboxTables = [
  'tracker_categories',
  'tracker_items',
  'daily_amal_logs',
  'dhikr_items',
  'dhikr_logs',
  'reading_items',
  'reading_logs',
  'dua_user_states',
  'reminder_categories',
  'reminder_rules',
  'prayer_logs',
  'kaza_trackers',
  'kaza_logs',
  'reflection_logs',
  'life_categories',
  'plan_blocks',
  'block_day_statuses',
  'goals',
  'goal_milestones',
  'plan_tasks',
  'weekly_reviews',
  'focus_sessions',
];
