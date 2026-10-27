import 'package:drift/drift.dart';

import '../../../src/core/database/app_database.dart';
import '../../../src/core/database/database_enums.dart';

/// What [AdoptedDefaultsMerger.merge] changed.
final class AdoptedDefaultsMergeResult {
  const AdoptedDefaultsMergeResult({
    required this.trackerCategories,
    required this.reminderCategories,
    required this.reminderRules,
  });

  static const none = AdoptedDefaultsMergeResult(
    trackerCategories: 0,
    reminderCategories: 0,
    reminderRules: 0,
  );

  final int trackerCategories;
  final int reminderCategories;
  final int reminderRules;

  int get total => trackerCategories + reminderCategories + reminderRules;
  bool get changedReminders => reminderCategories > 0 || reminderRules > 0;
}

/// Merges the default rows a guest brought into an account with the
/// account's own copies that the first pull downloaded.
///
/// A fresh install seeds default tracker categories, default reminder
/// categories and the core reminders with random remote ids. When guest data
/// is adopted into an account that already has cloud data, both copies used
/// to end up on the phone and on the server (categories twice, reminders
/// ringing twice). Pushing now waits for one full pull, and then this runs:
///
/// * Every guest default that never reached the server and has a cloud twin
///   is retired, and the cloud copy is kept (it is what the account's other
///   phones already use).
/// * Local rows that pointed at the guest copy (items in a category, rules in
///   a reminder category) are moved to the cloud copy.
/// * The guest copy's queued uploads are dropped, and queued uploads of other
///   rows that mention its remote id are rewritten to the cloud remote id.
///
/// Guest categories are deleted (nothing points at them any more). Guest core
/// rules are switched off and marked deleted but kept as local-only rows, so
/// the next reminder rebuild sees them and cancels their alarms.
///
/// Must run inside a transaction.
final class AdoptedDefaultsMerger {
  const AdoptedDefaultsMerger(this._database);

  final AppDatabase _database;

  Future<AdoptedDefaultsMergeResult> merge({
    required String userId,
    DateTime? now,
  }) async {
    final timestamp = (now ?? DateTime.now()).toUtc();
    final remoteIdRemap = <String, String>{};
    final retiredRemoteIds = <String>{};

    final trackerCategories = await _mergeTrackerCategories(
      userId,
      remoteIdRemap,
      retiredRemoteIds,
    );
    final reminderCategories = await _mergeReminderCategories(
      userId,
      remoteIdRemap,
      retiredRemoteIds,
    );
    final reminderRules = await _mergeCoreReminderRules(
      userId,
      timestamp,
      retiredRemoteIds,
    );

    if (retiredRemoteIds.isNotEmpty) {
      await _rewriteQueuedUploads(remoteIdRemap, retiredRemoteIds);
    }

    return AdoptedDefaultsMergeResult(
      trackerCategories: trackerCategories,
      reminderCategories: reminderCategories,
      reminderRules: reminderRules,
    );
  }

  Future<int> _mergeTrackerCategories(
    String userId,
    Map<String, String> remoteIdRemap,
    Set<String> retiredRemoteIds,
  ) async {
    final rows =
        await (_database.select(_database.trackerCategories)..where(
              (row) =>
                  row.isDefault.equals(true) &
                  row.deletedAt.isNull() &
                  row.userId.equals(userId),
            ))
            .get();
    final cloud = rows.where((row) => _isCloudRow(row.syncStatus)).toList();
    var merged = 0;
    for (final guest in rows.where(
      (row) => _isUnsentGuestRow(row.syncStatus, row.lastSyncedAt),
    )) {
      final twinIndex = cloud.indexWhere(
        (row) =>
            row.id != guest.id &&
            row.section == guest.section &&
            _sameName(row.name, guest.name),
      );
      if (twinIndex < 0) continue;
      final twin = cloud.removeAt(twinIndex);

      await (_database.update(_database.trackerItems)
            ..where((row) => row.categoryId.equals(guest.id)))
          .write(TrackerItemsCompanion(categoryId: Value(twin.id)));
      await (_database.update(_database.dailyAmalLogs)
            ..where((row) => row.snapshotItemCategoryId.equals(guest.id)))
          .write(
            DailyAmalLogsCompanion(snapshotItemCategoryId: Value(twin.id)),
          );
      await (_database.delete(
        _database.trackerCategories,
      )..where((row) => row.id.equals(guest.id))).go();

      remoteIdRemap[guest.remoteId] = twin.remoteId;
      retiredRemoteIds.add(guest.remoteId);
      merged++;
    }
    return merged;
  }

  Future<int> _mergeReminderCategories(
    String userId,
    Map<String, String> remoteIdRemap,
    Set<String> retiredRemoteIds,
  ) async {
    final rows =
        await (_database.select(_database.reminderCategories)..where(
              (row) =>
                  row.isDefault.equals(true) &
                  row.deletedAt.isNull() &
                  row.userId.equals(userId),
            ))
            .get();
    final cloud = rows.where((row) => _isCloudRow(row.syncStatus)).toList();
    var merged = 0;
    for (final guest in rows.where(
      (row) => _isUnsentGuestRow(row.syncStatus, row.lastSyncedAt),
    )) {
      final twinIndex = cloud.indexWhere(
        (row) => row.id != guest.id && _sameName(row.name, guest.name),
      );
      if (twinIndex < 0) continue;
      final twin = cloud.removeAt(twinIndex);

      await (_database.update(_database.reminderRules)
            ..where((row) => row.categoryId.equals(guest.id)))
          .write(ReminderRulesCompanion(categoryId: Value(twin.id)));
      await (_database.delete(
        _database.reminderCategories,
      )..where((row) => row.id.equals(guest.id))).go();

      remoteIdRemap[guest.remoteId] = twin.remoteId;
      retiredRemoteIds.add(guest.remoteId);
      merged++;
    }
    return merged;
  }

  Future<int> _mergeCoreReminderRules(
    String userId,
    DateTime now,
    Set<String> retiredRemoteIds,
  ) async {
    final rows =
        await (_database.select(_database.reminderRules)..where(
              (row) =>
                  row.isCore.equals(true) &
                  row.deletedAt.isNull() &
                  row.userId.equals(userId),
            ))
            .get();
    final cloud = rows.where((row) => _isCloudRow(row.syncStatus)).toList();
    var merged = 0;
    for (final guest in rows.where(
      (row) => _isUnsentGuestRow(row.syncStatus, row.lastSyncedAt),
    )) {
      final twinIndex = cloud.indexWhere(
        (row) =>
            row.id != guest.id &&
            row.targetType == guest.targetType &&
            row.targetId == guest.targetId,
      );
      if (twinIndex < 0) continue;
      cloud.removeAt(twinIndex);

      await (_database.update(
        _database.reminderRules,
      )..where((row) => row.id.equals(guest.id))).write(
        ReminderRulesCompanion(
          isEnabled: const Value(false),
          deletedAt: Value(now),
          updatedAt: Value(now),
          syncStatus: const Value(SyncRecordStatuses.localOnly),
        ),
      );

      retiredRemoteIds.add(guest.remoteId);
      merged++;
    }
    return merged;
  }

  Future<void> _rewriteQueuedUploads(
    Map<String, String> remoteIdRemap,
    Set<String> retiredRemoteIds,
  ) async {
    final queued =
        await (_database.select(_database.syncOutbox)..where(
              (row) => row.status.isIn(const [
                SyncOutboxStatuses.pending,
                SyncOutboxStatuses.failed,
              ]),
            ))
            .get();
    for (final operation in queued) {
      if (retiredRemoteIds.contains(operation.recordRemoteId)) {
        await (_database.delete(
          _database.syncOutbox,
        )..where((row) => row.id.equals(operation.id))).go();
        continue;
      }
      var payload = operation.payloadJson;
      for (final entry in remoteIdRemap.entries) {
        // Remote ids are UUIDs, so a plain text match only hits references.
        payload = payload.replaceAll(entry.key, entry.value);
      }
      if (payload == operation.payloadJson) continue;
      await (_database.update(_database.syncOutbox)
            ..where((row) => row.id.equals(operation.id)))
          .write(SyncOutboxCompanion(payloadJson: Value(payload)));
    }
  }

  static bool _isCloudRow(String syncStatus) =>
      syncStatus == SyncRecordStatuses.synced;

  /// Adopted guest rows are pending and were never accepted by the server.
  static bool _isUnsentGuestRow(String syncStatus, DateTime? lastSyncedAt) =>
      lastSyncedAt == null &&
      (syncStatus == SyncRecordStatuses.pending ||
          syncStatus == SyncRecordStatuses.failed);

  static bool _sameName(String a, String b) =>
      a.trim().toLowerCase() == b.trim().toLowerCase();
}
