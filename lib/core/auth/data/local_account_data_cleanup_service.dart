import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../src/core/database/app_database.dart';
import '../../../src/core/database/app_database_seed.dart';
import '../../../src/core/database/database_enums.dart';
import '../../../src/core/database/database_provider.dart';
import '../../sync/application/sync_retry_policy.dart';
import '../../sync/domain/device_only_settings.dart';

final localAccountDataCleanupProvider = Provider<LocalAccountDataCleanup>((
  ref,
) {
  return LocalAccountDataCleanupService(
    database: ref.watch(appDatabaseProvider),
  );
});

abstract interface class LocalAccountDataCleanup {
  /// With [ignoreUnsyncable], changes the server refused again and again
  /// (see [SyncRetryPolicy.isUnsyncable]) do not count.
  Future<bool> hasUnsyncedAccountWork({bool ignoreUnsyncable = false});

  /// True when there is unsynced work and all of it is unsyncable.
  Future<bool> hasOnlyUnsyncableAccountWork();

  /// How many queued changes the server keeps refusing.
  Future<int> countUnsyncableOperations();

  /// With [discardUnsyncable], unsyncable changes are dropped with the rest
  /// of the account's local data instead of blocking the sign-out.
  Future<void> clearForSignOut({bool discardUnsyncable = false});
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
  Future<bool> hasUnsyncedAccountWork({bool ignoreUnsyncable = false}) async {
    final outbox =
        await (_database.select(_database.syncOutbox)
              ..where((row) {
                final unsynced = row.status.isIn(const [
                  SyncOutboxStatuses.pending,
                  SyncOutboxStatuses.syncing,
                  SyncOutboxStatuses.failed,
                  SyncOutboxStatuses.conflict,
                ]);
                if (!ignoreUnsyncable) return unsynced;
                return unsynced & _isUnsyncableOperation(row).not();
              })
              ..limit(1))
            .get();
    if (outbox.isNotEmpty) return true;

    final conflicts =
        await (_database.select(_database.syncConflicts)
              ..where(
                (row) => row.resolutionStatus.isIn(const [
                  'pending',
                  'manual_required',
                  'failed_resolution',
                ]),
              )
              ..limit(1))
            .get();
    if (conflicts.isNotEmpty) return true;

    // A failed write may have marked its local row before the outbox insert.
    // Guard those rows as well instead of treating a missing outbox as synced.
    // A row whose only queued change is unsyncable is dropped with it.
    final unsyncableRowFilter = ignoreUnsyncable
        ? ' AND remote_id NOT IN (SELECT record_remote_id FROM sync_outbox '
              "WHERE status = '${SyncOutboxStatuses.failed}' "
              'AND attempt_count >= ${SyncRetryPolicy.unsyncableAfterAttempts} '
              "AND error_message LIKE '${SyncRetryPolicy.serverRejectedPrefix}%')"
        : '';
    for (final table in _syncableAccountTables) {
      final rows = await _database
          .customSelect(
            "SELECT 1 FROM $table WHERE user_id IS NOT NULL AND sync_status IN "
            "('pending', 'pending_create', 'pending_update', 'pending_delete', "
            "'syncing', 'failed', 'conflict')$unsyncableRowFilter LIMIT 1",
          )
          .get();
      if (rows.isNotEmpty) return true;
    }
    return false;
  }

  @override
  Future<bool> hasOnlyUnsyncableAccountWork() async {
    if (await countUnsyncableOperations() == 0) return false;
    return !await hasUnsyncedAccountWork(ignoreUnsyncable: true);
  }

  @override
  Future<int> countUnsyncableOperations() async {
    final count = _database.syncOutbox.id.count();
    final row =
        await (_database.selectOnly(_database.syncOutbox)
              ..addColumns([count])
              ..where(_isUnsyncableOperation(_database.syncOutbox)))
            .getSingle();
    return row.read(count) ?? 0;
  }

  @override
  Future<void> clearForSignOut({bool discardUnsyncable = false}) async {
    await _database.transaction(() async {
      if (await hasUnsyncedAccountWork(ignoreUnsyncable: discardUnsyncable)) {
        throw const UnsyncedAccountWorkException();
      }
      // How this phone is set up (language, theme, text, prayer location,
      // onboarding done) stays after sign-out, as a guest's own settings.
      final settingRows = await (_database.select(
        _database.appSettings,
      )..where((row) => row.deletedAt.isNull())).get();
      final keptSettings = <String, String>{
        for (final row in settingRows)
          if (isPhoneSettingKeptOnSignOut(row.key)) row.key: row.value,
      };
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

      // Day planner (schema 29).
      await _database.delete(_database.blockDayStatuses).go();
      await _database.delete(_database.planBlocks).go();
      await _database.delete(_database.lifeCategories).go();

      // Goals and tasks (schema 31).
      await _database.delete(_database.planTasks).go();
      await _database.delete(_database.goalMilestones).go();
      await _database.delete(_database.goals).go();

      // Weekly reviews (schema 32) and focus sessions (schema 33).
      await _database.delete(_database.weeklyReviews).go();
      await _database.delete(_database.focusSessions).go();

      await _database.delete(_database.syncOutbox).go();
      await _database.delete(_database.syncConflicts).go();

      // Sync cursors, account attachment, diagnostics, and derived reminder
      // state must never cross an account boundary. Only device identity and
      // the version of the bundled dua content are installation-scoped and
      // safe to retain.
      await (_database.delete(_database.syncMetadata)..where(
            (row) => row.key.isIn([
              SyncMetadataKeys.deviceId,
              duaContentVersionKey,
            ]).not(),
          ))
          .go();

      // Keep purge and anonymous reseed atomic. A failed seed must not leave
      // an empty or half-cleaned account database behind.
      await _database.seedInitialData();
      for (final entry in keptSettings.entries) {
        await _database
            .into(_database.appSettings)
            .insert(
              AppSettingsCompanion.insert(
                key: entry.key,
                value: entry.value,
                syncStatus: Value(SyncStatus.localOnly.value),
              ),
              mode: InsertMode.insertOrReplace,
            );
      }
    });
  }
}

Expression<bool> _isUnsyncableOperation($SyncOutboxTable row) {
  return row.status.equals(SyncOutboxStatuses.failed) &
      row.attemptCount.isBiggerOrEqualValue(
        SyncRetryPolicy.unsyncableAfterAttempts,
      ) &
      // coalesce: a NULL message must give false, not NULL, or `.not()`
      // would drop failed rows without a message from the unsynced check.
      coalesce([
        row.errorMessage,
        const Constant(''),
      ]).like('${SyncRetryPolicy.serverRejectedPrefix}%');
}

/// Settings about this phone rather than the account: they stay after
/// sign-out (with a new id and no owner), so signing out does not restart
/// onboarding or forget the language, theme, text size or prayer location.
bool isPhoneSettingKeptOnSignOut(String key) {
  const exact = {
    'onboarding.completed',
    'onboarding.setup_mode',
    'time_picker_style',
  };
  const prefixes = ['app.', 'arabic_font.', 'reading.', 'prayer.time.'];
  return exact.contains(key) ||
      prefixes.any(key.startsWith) ||
      // This phone's own settings (locks included) are not the account's.
      isDeviceOnlySetting(key);
}

/// What blocks a sign-out, for the log: queued changes by table and status
/// (with the most attempts and an error snippet), open conflicts, and
/// account rows still marked unsynced. Holds no user content.
Future<String> describeUnsyncedAccountWork(AppDatabase database) async {
  const open = "('pending', 'syncing', 'failed', 'conflict')";
  final parts = <String>[];
  final outbox = await database
      .customSelect(
        'SELECT table_name AS t, status AS s, COUNT(*) AS n, '
        'MAX(attempt_count) AS tries, MAX(error_message) AS err '
        'FROM sync_outbox WHERE status IN $open GROUP BY table_name, status',
      )
      .get();
  for (final row in outbox) {
    final error = row.read<String?>('err');
    final shortError = error == null
        ? ''
        : ' err=${error.length > 80 ? error.substring(0, 80) : error}';
    parts.add(
      'outbox ${row.read<String>('t')}/${row.read<String>('s')}='
      '${row.read<int>('n')} tries=${row.read<int?>('tries') ?? 0}$shortError',
    );
  }
  final conflicts = await database
      .customSelect(
        'SELECT resolution_status AS s, COUNT(*) AS n FROM sync_conflicts '
        "WHERE resolution_status IN ('pending', 'manual_required', "
        "'failed_resolution') GROUP BY resolution_status",
      )
      .get();
  for (final row in conflicts) {
    parts.add('conflicts ${row.read<String>('s')}=${row.read<int>('n')}');
  }
  for (final table in _syncableAccountTables) {
    final rows = await database
        .customSelect(
          'SELECT sync_status AS s, COUNT(*) AS n FROM $table '
          'WHERE user_id IS NOT NULL AND sync_status IN '
          "('pending', 'pending_create', 'pending_update', 'pending_delete', "
          "'syncing', 'failed', 'conflict') GROUP BY sync_status",
        )
        .get();
    for (final row in rows) {
      parts.add('$table/${row.read<String>('s')}=${row.read<int>('n')}');
    }
  }
  return parts.isEmpty ? 'nothing unsynced' : parts.join('; ');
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
  'life_categories',
  'plan_blocks',
  'block_day_statuses',
  'goals',
  'goal_milestones',
  'plan_tasks',
  'weekly_reviews',
  'focus_sessions',
];
