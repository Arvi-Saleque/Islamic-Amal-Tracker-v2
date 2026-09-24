import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../src/core/database/app_database.dart';
import '../../../src/core/database/app_database_seed.dart';
import '../../../src/core/database/database_enums.dart';
import '../../../src/core/database/database_provider.dart';

final localAccountDataCleanupProvider = Provider<LocalAccountDataCleanup>((
  ref,
) {
  return LocalAccountDataCleanupService(
    database: ref.watch(appDatabaseProvider),
  );
});

abstract interface class LocalAccountDataCleanup {
  Future<bool> hasUnsyncedAccountWork();
  Future<void> clearForSignOut();
}

class UnsyncedAccountWorkException implements Exception {
  const UnsyncedAccountWorkException();
}

/// Removes account-owned local state after a successful authentication sign-out.
///
/// Static prayer and dua catalogs are intentionally preserved. The stable
/// device ID is also retained so signing out does not register the same device
/// as a new installation. Fresh anonymous defaults are seeded after the purge
/// so the offline-first app remains usable while signed out.
class LocalAccountDataCleanupService implements LocalAccountDataCleanup {
  const LocalAccountDataCleanupService({required AppDatabase database})
    : _database = database;

  final AppDatabase _database;

  @override
  Future<bool> hasUnsyncedAccountWork() async {
    final outbox = await (_database.select(_database.syncOutbox)
          ..where((row) => row.status.isIn(const [
            SyncOutboxStatuses.pending,
            SyncOutboxStatuses.syncing,
            SyncOutboxStatuses.failed,
            SyncOutboxStatuses.conflict,
          ]))
          ..limit(1))
        .get();
    if (outbox.isNotEmpty) return true;

    final conflicts = await (_database.select(_database.syncConflicts)
          ..where((row) => row.resolutionStatus.isIn(const [
            'pending',
            'manual_required',
            'failed_resolution',
          ]))
          ..limit(1))
        .get();
    if (conflicts.isNotEmpty) return true;

    // A failed write may have marked its local row before the outbox insert.
    // Guard those rows as well instead of treating a missing outbox as synced.
    for (final table in _syncableAccountTables) {
      final rows = await _database.customSelect(
        "SELECT 1 FROM $table WHERE user_id IS NOT NULL AND sync_status IN "
        "('pending', 'pending_create', 'pending_update', 'pending_delete', "
        "'syncing', 'failed', 'conflict') LIMIT 1",
      ).get();
      if (rows.isNotEmpty) return true;
    }
    return false;
  }

  @override
  Future<void> clearForSignOut() async {
    await _database.transaction(() async {
      if (await hasUnsyncedAccountWork()) {
        throw const UnsyncedAccountWorkException();
      }
      // Delete children before parents. This stays explicit so adding a new
      // account-owned table requires a deliberate logout-privacy decision.
      await _database.delete(_database.smartReminderEvents).go();
      await _database.delete(_database.trackerActionEvents).go();
      await _database.delete(_database.homeRecommendationEvents).go();
      await _database.delete(_database.habitInsightCache).go();

      await _database.delete(_database.dailyAmalLogs).go();
      await _database.delete(_database.dhikrLogs).go();
      await _database.delete(_database.readingLogs).go();
      await _database.delete(_database.gunahLogs).go();
      await _database.delete(_database.trackerItems).go();
      await _database.delete(_database.trackerCategories).go();

      await _database.delete(_database.duaUserStates).go();
      await _database.delete(_database.prayerLogs).go();
      await _database.delete(_database.kazaLogs).go();
      await _database.delete(_database.kazaTrackers).go();
      await _database.delete(_database.reminderRules).go();
      await _database.delete(_database.reminderCategories).go();
      await _database.delete(_database.appSettings).go();
      await _database.delete(_database.prayerTimeCaches).go();

      await _database.delete(_database.syncOutbox).go();
      await _database.delete(_database.syncConflicts).go();

      // Sync cursors, account attachment, diagnostics, and derived reminder
      // state must never cross an account boundary. Only device identity is
      // installation-scoped and safe to retain.
      await (_database.delete(
        _database.syncMetadata,
      )..where((row) => row.key.equals(SyncMetadataKeys.deviceId).not())).go();

      // Keep purge and anonymous reseed atomic. A failed seed must not leave
      // an empty or half-cleaned account database behind.
      await _database.seedInitialData();
    });
  }
}

const _syncableAccountTables = <String>[
  'app_settings',
  'tracker_categories',
  'tracker_items',
  'daily_amal_logs',
  'dhikr_logs',
  'reading_logs',
  'gunah_logs',
  'prayer_logs',
  'kaza_trackers',
  'kaza_logs',
  'reminder_categories',
  'reminder_rules',
  'dua_user_states',
];
