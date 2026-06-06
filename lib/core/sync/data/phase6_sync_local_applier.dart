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
  }) {
    Phase6SyncTables.requireAllowed(tableName);
    return _updateSyncState(
      tableName: tableName,
      originalRemoteId: originalRemoteId,
      recordRemoteId: recordRemoteId,
      syncStatus: SyncRecordStatuses.synced,
      lastSyncedAt: Value(lastSyncedAt),
      version: serverVersion == null
          ? const Value.absent()
          : Value(serverVersion),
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
