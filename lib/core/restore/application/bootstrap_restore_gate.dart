import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../src/core/database/app_database.dart';
import '../../../src/core/database/database_enums.dart';
import '../../../src/core/database/database_provider.dart';
import '../../../src/core/sync/sync_metadata_dao.dart';

final bootstrapRestoreGateProvider = Provider<BootstrapRestoreGate>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return BootstrapRestoreGate(database: database);
});

enum BootstrapRestoreEligibilityState {
  freshLocalDatabase,
  sameUserAlreadyRestored,
  sameUserNeedsNormalPull,
  differentUserLocalDataExists,
  localUnsyncedAnonymousDataExists,
}

final class BootstrapRestoreDecision {
  const BootstrapRestoreDecision({
    required this.state,
    required this.shouldRunBootstrapRestore,
    required this.freshLocalDatabase,
    required this.currentUserId,
    required this.lastFullRestoreAt,
    required this.lastPullCursor,
    required this.signedInUserRowCount,
    required this.otherUserRowCount,
    required this.anonymousUserDataRowCount,
    required this.unsyncedOutboxCount,
  });

  final BootstrapRestoreEligibilityState state;
  final bool shouldRunBootstrapRestore;
  final bool freshLocalDatabase;
  final String? currentUserId;
  final String? lastFullRestoreAt;
  final String? lastPullCursor;
  final int signedInUserRowCount;
  final int otherUserRowCount;
  final int anonymousUserDataRowCount;
  final int unsyncedOutboxCount;
}

final class BootstrapRestoreGate {
  BootstrapRestoreGate({
    required AppDatabase database,
    SyncMetadataDao? metadataDao,
  }) : _database = database,
       _metadataDao = metadataDao ?? SyncMetadataDao(database);

  final AppDatabase _database;
  final SyncMetadataDao _metadataDao;

  Future<BootstrapRestoreDecision> evaluate({
    required String signedInUserId,
  }) async {
    if (signedInUserId.trim().isEmpty) {
      throw ArgumentError.value(
        signedInUserId,
        'signedInUserId',
        'Must not be empty.',
      );
    }

    final currentUserId = _blankToNull(
      await _metadataDao.getValue(SyncMetadataKeys.currentUserId),
    );
    final lastFullRestoreAt = _blankToNull(
      await _metadataDao.getValue(SyncMetadataKeys.lastFullRestoreAt),
    );
    final lastPullCursor = _blankToNull(
      await _metadataDao.getValue(SyncMetadataKeys.lastPullCursor),
    );
    final resumeSnapshotCursor = _blankToNull(
      await _metadataDao.getValue('bootstrap_resume_snapshot_cursor'),
    );

    final signedInUserRowCount = await _countRowsForUser(signedInUserId);
    final otherUserRowCount = await _countRowsForOtherUsers(signedInUserId);
    final anonymousUserDataRowCount = await _countAnonymousUserDataRows();
    final unsyncedOutboxCount = await _countUnsyncedOutboxForUser(
      signedInUserId: signedInUserId,
      currentUserId: currentUserId,
    );

    final hasSignedInUserRows = signedInUserRowCount > 0;
    final hasOtherUserRows = otherUserRowCount > 0;
    final hasAnonymousUserData =
        anonymousUserDataRowCount > 0 ||
        (currentUserId == null && unsyncedOutboxCount > 0);
    final hasAnyLocalData =
        hasSignedInUserRows ||
        hasOtherUserRows ||
        anonymousUserDataRowCount > 0;
    final noCloudIdentity = currentUserId == null;

    if (noCloudIdentity && !hasAnyLocalData && unsyncedOutboxCount == 0) {
      return _decision(
        state: BootstrapRestoreEligibilityState.freshLocalDatabase,
        shouldRunBootstrapRestore: true,
        freshLocalDatabase: true,
        currentUserId: currentUserId,
        lastFullRestoreAt: lastFullRestoreAt,
        lastPullCursor: lastPullCursor,
        signedInUserRowCount: signedInUserRowCount,
        otherUserRowCount: otherUserRowCount,
        anonymousUserDataRowCount: anonymousUserDataRowCount,
        unsyncedOutboxCount: unsyncedOutboxCount,
      );
    }

    if (hasOtherUserRows) {
      return _decision(
        state: BootstrapRestoreEligibilityState.differentUserLocalDataExists,
        shouldRunBootstrapRestore: false,
        freshLocalDatabase: false,
        currentUserId: currentUserId,
        lastFullRestoreAt: lastFullRestoreAt,
        lastPullCursor: lastPullCursor,
        signedInUserRowCount: signedInUserRowCount,
        otherUserRowCount: otherUserRowCount,
        anonymousUserDataRowCount: anonymousUserDataRowCount,
        unsyncedOutboxCount: unsyncedOutboxCount,
      );
    }

    if (hasAnonymousUserData && noCloudIdentity) {
      return _decision(
        state:
            BootstrapRestoreEligibilityState.localUnsyncedAnonymousDataExists,
        shouldRunBootstrapRestore: false,
        freshLocalDatabase: false,
        currentUserId: currentUserId,
        lastFullRestoreAt: lastFullRestoreAt,
        lastPullCursor: lastPullCursor,
        signedInUserRowCount: signedInUserRowCount,
        otherUserRowCount: otherUserRowCount,
        anonymousUserDataRowCount: anonymousUserDataRowCount,
        unsyncedOutboxCount: unsyncedOutboxCount,
      );
    }

    if (currentUserId != null && currentUserId != signedInUserId) {
      return _decision(
        state: BootstrapRestoreEligibilityState.differentUserLocalDataExists,
        shouldRunBootstrapRestore: false,
        freshLocalDatabase: false,
        currentUserId: currentUserId,
        lastFullRestoreAt: lastFullRestoreAt,
        lastPullCursor: lastPullCursor,
        signedInUserRowCount: signedInUserRowCount,
        otherUserRowCount: otherUserRowCount,
        anonymousUserDataRowCount: anonymousUserDataRowCount,
        unsyncedOutboxCount: unsyncedOutboxCount,
      );
    }

    if (currentUserId == signedInUserId && lastFullRestoreAt != null) {
      return _decision(
        state: BootstrapRestoreEligibilityState.sameUserAlreadyRestored,
        shouldRunBootstrapRestore: false,
        freshLocalDatabase: false,
        currentUserId: currentUserId,
        lastFullRestoreAt: lastFullRestoreAt,
        lastPullCursor: lastPullCursor,
        signedInUserRowCount: signedInUserRowCount,
        otherUserRowCount: otherUserRowCount,
        anonymousUserDataRowCount: anonymousUserDataRowCount,
        unsyncedOutboxCount: unsyncedOutboxCount,
      );
    }

    if (currentUserId == signedInUserId &&
        lastFullRestoreAt == null &&
        (!hasSignedInUserRows || resumeSnapshotCursor != null) &&
        !hasOtherUserRows &&
        anonymousUserDataRowCount == 0 &&
        unsyncedOutboxCount == 0) {
      return _decision(
        state: BootstrapRestoreEligibilityState.freshLocalDatabase,
        shouldRunBootstrapRestore: true,
        freshLocalDatabase: true,
        currentUserId: currentUserId,
        lastFullRestoreAt: lastFullRestoreAt,
        lastPullCursor: lastPullCursor,
        signedInUserRowCount: signedInUserRowCount,
        otherUserRowCount: otherUserRowCount,
        anonymousUserDataRowCount: anonymousUserDataRowCount,
        unsyncedOutboxCount: unsyncedOutboxCount,
      );
    }

    return _decision(
      state: BootstrapRestoreEligibilityState.sameUserNeedsNormalPull,
      shouldRunBootstrapRestore: false,
      freshLocalDatabase: false,
      currentUserId: currentUserId,
      lastFullRestoreAt: lastFullRestoreAt,
      lastPullCursor: lastPullCursor,
      signedInUserRowCount: signedInUserRowCount,
      otherUserRowCount: otherUserRowCount,
      anonymousUserDataRowCount: anonymousUserDataRowCount,
      unsyncedOutboxCount: unsyncedOutboxCount,
    );
  }

  BootstrapRestoreDecision _decision({
    required BootstrapRestoreEligibilityState state,
    required bool shouldRunBootstrapRestore,
    required bool freshLocalDatabase,
    required String? currentUserId,
    required String? lastFullRestoreAt,
    required String? lastPullCursor,
    required int signedInUserRowCount,
    required int otherUserRowCount,
    required int anonymousUserDataRowCount,
    required int unsyncedOutboxCount,
  }) {
    return BootstrapRestoreDecision(
      state: state,
      shouldRunBootstrapRestore: shouldRunBootstrapRestore,
      freshLocalDatabase: freshLocalDatabase,
      currentUserId: currentUserId,
      lastFullRestoreAt: lastFullRestoreAt,
      lastPullCursor: lastPullCursor,
      signedInUserRowCount: signedInUserRowCount,
      otherUserRowCount: otherUserRowCount,
      anonymousUserDataRowCount: anonymousUserDataRowCount,
      unsyncedOutboxCount: unsyncedOutboxCount,
    );
  }

  Future<int> _countRowsForUser(String userId) {
    return _sumSyncableRows("user_id = ? AND sync_status != 'local_only'", [
      userId,
    ]);
  }

  Future<int> _countRowsForOtherUsers(String userId) {
    return _sumSyncableRows(
      "user_id IS NOT NULL AND user_id <> ? AND sync_status != 'local_only'",
      [userId],
    );
  }

  Future<int> _countAnonymousUserDataRows() {
    return _sumRowsByTableWhere((tableName) {
      final baseWhere = "user_id IS NULL AND id NOT LIKE 'seed-%'";
      return switch (tableName) {
        'app_settings' => "$baseWhere AND NOT (sync_status = 'local_only')",
        'tracker_categories' => "$baseWhere AND NOT (is_default = 1)",
        'tracker_items' => "$baseWhere AND NOT (is_default = 1)",
        'reminder_categories' => "$baseWhere AND NOT (is_default = 1)",
        'reminder_rules' => "$baseWhere AND NOT (is_core = 1)",
        'prayer_logs' =>
          "$baseWhere AND NOT (sync_status = 'local_only' "
              "AND fard_status = 'not_marked' "
              "AND jamaat_status = 'not_applicable' "
              "AND deleted_at IS NULL)",
        _ => baseWhere,
      };
    });
  }

  Future<int> _sumSyncableRows(
    String whereClause,
    List<String> variables,
  ) async {
    return _sumRowsByTableWhere((_) => whereClause, variables: variables);
  }

  Future<int> _sumRowsByTableWhere(
    String Function(String tableName) whereForTable, {
    List<String> variables = const [],
  }) async {
    var total = 0;
    for (final tableName in _significantDataTables) {
      final whereClause = whereForTable(tableName);
      final row = await _database
          .customSelect(
            'SELECT COUNT(*) AS count FROM $tableName WHERE $whereClause',
            variables: [for (final value in variables) Variable(value)],
          )
          .getSingle();
      total += row.read<int>('count');
    }
    return total;
  }

  Future<int> _countUnsyncedOutboxForUser({
    required String signedInUserId,
    required String? currentUserId,
  }) async {
    final rows =
        await (_database.select(_database.syncOutbox)..where(
              (row) =>
                  row.status.isIn(_unsyncedOutboxStatuses) &
                  row.recordTableName.isIn(_significantDataTables),
            ))
            .get();

    var count = 0;
    for (final row in rows) {
      final payloadUserId = _payloadUserId(row.payloadJson);
      if (payloadUserId == signedInUserId ||
          (payloadUserId == null && currentUserId == signedInUserId) ||
          (payloadUserId == null && currentUserId == null)) {
        count += 1;
      }
    }
    return count;
  }

  String? _payloadUserId(String payloadJson) {
    try {
      final decoded = jsonDecode(payloadJson);
      if (decoded is Map<String, dynamic>) {
        final value = decoded['user_id'] ?? decoded['userId'];
        if (value is String && value.trim().isNotEmpty) return value;
      }
    } catch (_) {
      return null;
    }
    return null;
  }
}

const _significantDataTables = [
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

const _unsyncedOutboxStatuses = {
  SyncOutboxStatuses.pending,
  SyncOutboxStatuses.syncing,
  SyncOutboxStatuses.failed,
  SyncOutboxStatuses.conflict,
};

String? _blankToNull(String? value) {
  final trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  return trimmed;
}
