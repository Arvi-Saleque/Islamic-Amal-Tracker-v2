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
  Future<void> clearForSignOut();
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
  Future<void> clearForSignOut() async {
    await _database.transaction(() async {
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
    });

    await _database.seedInitialData();
  }
}
