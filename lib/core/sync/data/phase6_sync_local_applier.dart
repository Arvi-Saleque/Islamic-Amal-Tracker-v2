import 'package:drift/drift.dart';

import '../../../src/core/database/app_database.dart';
import '../../../src/core/database/database_enums.dart';
import '../domain/phase6_sync_tables.dart';
import '../domain/sync_table_names.dart';

final class Phase6SyncLocalApplier {
  const Phase6SyncLocalApplier(this._database);

  final AppDatabase _database;

  Future<void> markSynced({
    required String tableName,
    required String originalRemoteId,
    required String recordRemoteId,
    required DateTime lastSyncedAt,
    int? serverVersion,
    DateTime? serverUpdatedAt,
    bool preservePending = false,
  }) {
    Phase6SyncTables.requireAllowed(tableName);
    return _updateSyncState(
      tableName: tableName,
      originalRemoteId: originalRemoteId,
      recordRemoteId: recordRemoteId,
      syncStatus: preservePending
          ? SyncRecordStatuses.pending
          : SyncRecordStatuses.synced,
      lastSyncedAt: Value(lastSyncedAt),
      version: preservePending
          ? const Value.absent()
          : (serverVersion == null
                ? const Value.absent()
                : Value(serverVersion)),
      updatedAt: preservePending
          ? const Value.absent()
          : (serverUpdatedAt == null
                ? const Value.absent()
                : Value(serverUpdatedAt.toUtc())),
    );
  }

  Future<void> markConflict({
    required String tableName,
    required String originalRemoteId,
    required String recordRemoteId,
  }) {
    Phase6SyncTables.requireAllowed(tableName);
    return _updateSyncState(
      tableName: tableName,
      originalRemoteId: originalRemoteId,
      recordRemoteId: recordRemoteId,
      syncStatus: SyncRecordStatuses.conflict,
    );
  }

  Future<void> _updateSyncState({
    required String tableName,
    required String originalRemoteId,
    required String recordRemoteId,
    required String syncStatus,
    Value<DateTime?> lastSyncedAt = const Value.absent(),
    Value<int> version = const Value.absent(),
    Value<DateTime> updatedAt = const Value.absent(),
  }) {
    return switch (tableName) {
      SyncTableNames.appSettings =>
        (_database.update(_database.appSettings)..where(
              (row) =>
                  row.remoteId.equals(originalRemoteId) |
                  row.remoteId.equals(recordRemoteId),
            ))
            .write(
              AppSettingsCompanion(
                remoteId: Value(recordRemoteId),
                syncStatus: Value(syncStatus),
                lastSyncedAt: lastSyncedAt,
                version: version,
                updatedAt: updatedAt,
              ),
            ),
      SyncTableNames.trackerCategories =>
        (_database.update(_database.trackerCategories)..where(
              (row) =>
                  row.remoteId.equals(originalRemoteId) |
                  row.remoteId.equals(recordRemoteId),
            ))
            .write(
              TrackerCategoriesCompanion(
                remoteId: Value(recordRemoteId),
                syncStatus: Value(syncStatus),
                lastSyncedAt: lastSyncedAt,
                version: version,
                updatedAt: updatedAt,
              ),
            ),
      SyncTableNames.trackerItems ||
      SyncTableNames.dhikrItems ||
      SyncTableNames.readingItems =>
        (_database.update(_database.trackerItems)..where(
              (row) =>
                  row.remoteId.equals(originalRemoteId) |
                  row.remoteId.equals(recordRemoteId),
            ))
            .write(
              TrackerItemsCompanion(
                remoteId: Value(recordRemoteId),
                syncStatus: Value(syncStatus),
                lastSyncedAt: lastSyncedAt,
                version: version,
                updatedAt: updatedAt,
              ),
            ),
      SyncTableNames.dailyAmalLogs =>
        (_database.update(_database.dailyAmalLogs)..where(
              (row) =>
                  row.remoteId.equals(originalRemoteId) |
                  row.remoteId.equals(recordRemoteId),
            ))
            .write(
              DailyAmalLogsCompanion(
                remoteId: Value(recordRemoteId),
                syncStatus: Value(syncStatus),
                lastSyncedAt: lastSyncedAt,
                version: version,
                updatedAt: updatedAt,
              ),
            ),
      SyncTableNames.dhikrLogs =>
        (_database.update(_database.dhikrLogs)..where(
              (row) =>
                  row.remoteId.equals(originalRemoteId) |
                  row.remoteId.equals(recordRemoteId),
            ))
            .write(
              DhikrLogsCompanion(
                remoteId: Value(recordRemoteId),
                syncStatus: Value(syncStatus),
                lastSyncedAt: lastSyncedAt,
                version: version,
                updatedAt: updatedAt,
              ),
            ),
      SyncTableNames.readingLogs =>
        (_database.update(_database.readingLogs)..where(
              (row) =>
                  row.remoteId.equals(originalRemoteId) |
                  row.remoteId.equals(recordRemoteId),
            ))
            .write(
              ReadingLogsCompanion(
                remoteId: Value(recordRemoteId),
                syncStatus: Value(syncStatus),
                lastSyncedAt: lastSyncedAt,
                version: version,
                updatedAt: updatedAt,
              ),
            ),
      SyncTableNames.reflectionLogs =>
        (_database.update(_database.gunahLogs)..where(
              (row) =>
                  row.remoteId.equals(originalRemoteId) |
                  row.remoteId.equals(recordRemoteId),
            ))
            .write(
              GunahLogsCompanion(
                remoteId: Value(recordRemoteId),
                syncStatus: Value(syncStatus),
                lastSyncedAt: lastSyncedAt,
                version: version,
                updatedAt: updatedAt,
              ),
            ),
      SyncTableNames.prayerLogs =>
        (_database.update(_database.prayerLogs)..where(
              (row) =>
                  row.remoteId.equals(originalRemoteId) |
                  row.remoteId.equals(recordRemoteId),
            ))
            .write(
              PrayerLogsCompanion(
                remoteId: Value(recordRemoteId),
                syncStatus: Value(syncStatus),
                lastSyncedAt: lastSyncedAt,
                version: version,
                updatedAt: updatedAt,
              ),
            ),
      SyncTableNames.kazaTrackers =>
        (_database.update(_database.kazaTrackers)..where(
              (row) =>
                  row.remoteId.equals(originalRemoteId) |
                  row.remoteId.equals(recordRemoteId),
            ))
            .write(
              KazaTrackersCompanion(
                remoteId: Value(recordRemoteId),
                syncStatus: Value(syncStatus),
                lastSyncedAt: lastSyncedAt,
                version: version,
                updatedAt: updatedAt,
              ),
            ),
      SyncTableNames.kazaLogs =>
        (_database.update(_database.kazaLogs)..where(
              (row) =>
                  row.remoteId.equals(originalRemoteId) |
                  row.remoteId.equals(recordRemoteId),
            ))
            .write(
              KazaLogsCompanion(
                remoteId: Value(recordRemoteId),
                syncStatus: Value(syncStatus),
                lastSyncedAt: lastSyncedAt,
                version: version,
                updatedAt: updatedAt,
              ),
            ),
      SyncTableNames.duaUserStates =>
        (_database.update(_database.duaUserStates)..where(
              (row) =>
                  row.remoteId.equals(originalRemoteId) |
                  row.remoteId.equals(recordRemoteId),
            ))
            .write(
              DuaUserStatesCompanion(
                remoteId: Value(recordRemoteId),
                syncStatus: Value(syncStatus),
                lastSyncedAt: lastSyncedAt,
                version: version,
                updatedAt: updatedAt,
              ),
            ),
      SyncTableNames.reminderCategories =>
        (_database.update(_database.reminderCategories)..where(
              (row) =>
                  row.remoteId.equals(originalRemoteId) |
                  row.remoteId.equals(recordRemoteId),
            ))
            .write(
              ReminderCategoriesCompanion(
                remoteId: Value(recordRemoteId),
                syncStatus: Value(syncStatus),
                lastSyncedAt: lastSyncedAt,
                version: version,
                updatedAt: updatedAt,
              ),
            ),
      SyncTableNames.reminderRules =>
        (_database.update(_database.reminderRules)..where(
              (row) =>
                  row.remoteId.equals(originalRemoteId) |
                  row.remoteId.equals(recordRemoteId),
            ))
            .write(
              ReminderRulesCompanion(
                remoteId: Value(recordRemoteId),
                syncStatus: Value(syncStatus),
                lastSyncedAt: lastSyncedAt,
                version: version,
                updatedAt: updatedAt,
              ),
            ),
      SyncTableNames.lifeCategories =>
        (_database.update(_database.lifeCategories)..where(
              (row) =>
                  row.remoteId.equals(originalRemoteId) |
                  row.remoteId.equals(recordRemoteId),
            ))
            .write(
              LifeCategoriesCompanion(
                remoteId: Value(recordRemoteId),
                syncStatus: Value(syncStatus),
                lastSyncedAt: lastSyncedAt,
                version: version,
                updatedAt: updatedAt,
              ),
            ),
      SyncTableNames.planBlocks =>
        (_database.update(_database.planBlocks)..where(
              (row) =>
                  row.remoteId.equals(originalRemoteId) |
                  row.remoteId.equals(recordRemoteId),
            ))
            .write(
              PlanBlocksCompanion(
                remoteId: Value(recordRemoteId),
                syncStatus: Value(syncStatus),
                lastSyncedAt: lastSyncedAt,
                version: version,
                updatedAt: updatedAt,
              ),
            ),
      SyncTableNames.blockDayStatuses =>
        (_database.update(_database.blockDayStatuses)..where(
              (row) =>
                  row.remoteId.equals(originalRemoteId) |
                  row.remoteId.equals(recordRemoteId),
            ))
            .write(
              BlockDayStatusesCompanion(
                remoteId: Value(recordRemoteId),
                syncStatus: Value(syncStatus),
                lastSyncedAt: lastSyncedAt,
                version: version,
                updatedAt: updatedAt,
              ),
            ),
      SyncTableNames.goals =>
        (_database.update(_database.goals)..where(
              (row) =>
                  row.remoteId.equals(originalRemoteId) |
                  row.remoteId.equals(recordRemoteId),
            ))
            .write(
              GoalsCompanion(
                remoteId: Value(recordRemoteId),
                syncStatus: Value(syncStatus),
                lastSyncedAt: lastSyncedAt,
                version: version,
                updatedAt: updatedAt,
              ),
            ),
      SyncTableNames.goalMilestones =>
        (_database.update(_database.goalMilestones)..where(
              (row) =>
                  row.remoteId.equals(originalRemoteId) |
                  row.remoteId.equals(recordRemoteId),
            ))
            .write(
              GoalMilestonesCompanion(
                remoteId: Value(recordRemoteId),
                syncStatus: Value(syncStatus),
                lastSyncedAt: lastSyncedAt,
                version: version,
                updatedAt: updatedAt,
              ),
            ),
      SyncTableNames.planTasks =>
        (_database.update(_database.planTasks)..where(
              (row) =>
                  row.remoteId.equals(originalRemoteId) |
                  row.remoteId.equals(recordRemoteId),
            ))
            .write(
              PlanTasksCompanion(
                remoteId: Value(recordRemoteId),
                syncStatus: Value(syncStatus),
                lastSyncedAt: lastSyncedAt,
                version: version,
                updatedAt: updatedAt,
              ),
            ),
      SyncTableNames.weeklyReviews =>
        (_database.update(_database.weeklyReviews)..where(
              (row) =>
                  row.remoteId.equals(originalRemoteId) |
                  row.remoteId.equals(recordRemoteId),
            ))
            .write(
              WeeklyReviewsCompanion(
                remoteId: Value(recordRemoteId),
                syncStatus: Value(syncStatus),
                lastSyncedAt: lastSyncedAt,
                version: version,
                updatedAt: updatedAt,
              ),
            ),
      SyncTableNames.focusSessions =>
        (_database.update(_database.focusSessions)..where(
              (row) =>
                  row.remoteId.equals(originalRemoteId) |
                  row.remoteId.equals(recordRemoteId),
            ))
            .write(
              FocusSessionsCompanion(
                remoteId: Value(recordRemoteId),
                syncStatus: Value(syncStatus),
                lastSyncedAt: lastSyncedAt,
                version: version,
                updatedAt: updatedAt,
              ),
            ),
      _ => throw ArgumentError.value(
        tableName,
        'tableName',
        'Table "$tableName" is not allowed in Backend Phase 6 push sync.',
      ),
    };
  }
}
