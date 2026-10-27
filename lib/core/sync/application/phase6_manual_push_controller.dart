import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/supabase_auth_repository.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import '../../restore/application/bootstrap_restore_gate.dart';
import '../../restore/application/post_restore_rebuilder_provider.dart';
import '../../restore/domain/post_restore_rebuilder.dart';
import '../../supabase/supabase_client_provider.dart';
import '../data/phase6_sync_local_applier.dart';
import '../data/phase7_sync_remote_applier.dart';
import '../data/sync_metadata_repository.dart';
import '../domain/phase6_sync_tables.dart';
import '../domain/sync_pull_client.dart';
import '../domain/sync_pull_models.dart';
import '../domain/sync_push_client.dart';
import '../domain/sync_push_models.dart';
import '../infrastructure/connectivity_sync_checker.dart';
import '../infrastructure/supabase_sync_pull_client.dart';
import '../infrastructure/supabase_sync_push_client.dart';
import '../../../src/core/database/app_database.dart';
import '../../../src/core/database/database_enums.dart';
import '../../../src/core/database/database_provider.dart';
import '../../../src/core/sync/sync_metadata_dao.dart';
import '../../../src/core/sync/sync_outbox_dao.dart';
import 'sync_batcher.dart';
import 'sync_account_generation.dart';
import 'sync_connectivity_checker.dart';
import '../data/sync_conflict_resolver.dart';
import 'post_pull_reminder_rebuild.dart';
import 'sync_engine.dart';
import 'sync_startup_coordinator.dart';
import '../../utils/log_sanitizer.dart';

final syncOutboxDaoProvider = Provider<SyncOutboxDao>((ref) {
  return SyncOutboxDao(ref.watch(appDatabaseProvider));
});

final syncMetadataDaoProvider = Provider<SyncMetadataDao>((ref) {
  return SyncMetadataDao(ref.watch(appDatabaseProvider));
});

final syncConnectivityCheckerProvider = Provider<SyncConnectivityChecker>((
  ref,
) {
  return ConnectivitySyncChecker();
});

final syncPushClientProvider = Provider<SyncPushClient>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return const _UnavailableSyncPushClient();
  return SupabaseSyncPushClient(client);
});

final syncPullClientProvider = Provider<SyncPullClient>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return const _UnavailableSyncPullClient();
  return SupabaseSyncPullClient(client);
});

final syncBatcherProvider = Provider<SyncBatcher>((ref) {
  return SyncBatcher(
    ref.watch(syncOutboxDaoProvider),
    includeFailed: true,
    database: ref.watch(appDatabaseProvider),
  );
});

final postPullReminderRebuildProvider = Provider<PostPullReminderRebuild>((
  ref,
) {
  return PostPullReminderRebuild(
    metadataRepository: ref.watch(syncMetadataRepositoryProvider),
    rebuild: (isCurrent) async {
      final result = await ref
          .read(postRestoreRebuilderProvider)
          .rebuildAfterRestore(
            PostRestoreRebuildRequest.reminderPullChanges(
              shouldContinue: isCurrent,
            ),
          );
      return result.remindersRescheduled;
    },
  );
});

final syncEngineProvider = Provider<SyncEngine>((ref) {
  final database = ref.watch(appDatabaseProvider);
  final reminderRebuild = ref.watch(postPullReminderRebuildProvider);
  return SyncEngine(
    authRepository: ref.watch(authRepositoryProvider),
    metadataRepository: ref.watch(syncMetadataRepositoryProvider),
    connectivityChecker: ref.watch(syncConnectivityCheckerProvider),
    batcher: ref.watch(syncBatcherProvider),
    pushClient: ref.watch(syncPushClientProvider),
    pullClient: ref.watch(syncPullClientProvider),
    outboxDao: ref.watch(syncOutboxDaoProvider),
    localApplier: Phase6SyncLocalApplier(database),
    remoteApplier: Phase7SyncRemoteApplier(database),
    database: database,
    conflictResolver: ref.watch(syncConflictResolverProvider),
    accountGenerationGuard: ref.watch(syncAccountGenerationProvider),
    postPullChangeHandler: reminderRebuild.onPulledChanges,
    postPullRunHandler: reminderRebuild.retryIfPending,
  );
});

final syncRunPushOnceProvider = Provider<Future<SyncPushRunResult> Function()>((
  ref,
) {
  return ref.watch(syncEngineProvider).runPushOnce;
});

final syncRunPullOnceProvider = Provider<Future<SyncPullRunResult> Function()>((
  ref,
) {
  return ref.watch(syncEngineProvider).runPullOnce;
});

final phase6ManualPushControllerProvider =
    AsyncNotifierProvider<Phase6ManualPushController, Phase6ManualPushState>(
      Phase6ManualPushController.new,
    );

final class Phase6ManualPushState {
  const Phase6ManualPushState({
    required this.counts,
    required this.diagnostics,
    this.lastPushAttemptAt,
    this.lastPullAttemptAt,
    this.lastPushSuccessAt,
    this.lastPullSuccessAt,
    this.lastSyncSuccessAt,
    this.lastFullRestoreAt,
    this.lastBootstrapRestoreStatus,
    this.lastBootstrapRestoreError,
    this.lastBootstrapRestoreEligibilityState,
    this.lastRestoreActionMessage,
    this.lastPullCursor,
    required this.lastPullCursorExists,
    this.currentUserId,
    this.deviceId,
    required this.bootstrapTableCounts,
    this.lastResult,
    this.lastPullResult,
    this.pushBatchSize,
    this.lastPushedBatchCount,
    this.totalPushedOperations,
    this.lastPullPageCount,
    this.lastBootstrapRestoredTable,
    this.lastBootstrapRestoredRowCount,
    this.lastSyncDurationMs,
    this.staleSyncingRecoveredCount,
    this.lastAutoSyncStatus,
    this.lastAutoSyncError,
  });

  final Phase6OutboxCounts counts;
  final Phase6SyncDiagnostics diagnostics;
  final DateTime? lastPushAttemptAt;
  final DateTime? lastPullAttemptAt;
  final DateTime? lastPushSuccessAt;
  final DateTime? lastPullSuccessAt;
  final DateTime? lastSyncSuccessAt;
  final DateTime? lastFullRestoreAt;
  final String? lastBootstrapRestoreStatus;
  final String? lastBootstrapRestoreError;
  final String? lastBootstrapRestoreEligibilityState;
  final String? lastRestoreActionMessage;
  final String? lastPullCursor;
  final bool lastPullCursorExists;
  final String? currentUserId;
  final String? deviceId;
  final Phase8BootstrapTableCounts bootstrapTableCounts;
  final Phase6ManualPushResult? lastResult;
  final Phase7ManualPullResult? lastPullResult;
  final int? pushBatchSize;
  final int? lastPushedBatchCount;
  final int? totalPushedOperations;
  final int? lastPullPageCount;
  final String? lastBootstrapRestoredTable;
  final int? lastBootstrapRestoredRowCount;
  final String? lastSyncDurationMs;
  final int? staleSyncingRecoveredCount;
  final String? lastAutoSyncStatus;
  final String? lastAutoSyncError;
}

final class Phase8BootstrapTableCounts {
  const Phase8BootstrapTableCounts({
    required this.appSettings,
    required this.trackerCategories,
    required this.trackerItems,
  });

  final int appSettings;
  final int trackerCategories;
  final int trackerItems;

  Map<String, int> toJson() {
    return {
      'app_settings': appSettings,
      'tracker_categories': trackerCategories,
      'tracker_items': trackerItems,
    };
  }
}

final class Phase6OutboxCounts {
  const Phase6OutboxCounts({
    required this.pending,
    required this.failed,
    required this.conflict,
  });

  final int pending;
  final int failed;
  final int conflict;
}

final class Phase6SyncDiagnostics {
  const Phase6SyncDiagnostics({
    required this.totalPendingOutboxCount,
    required this.phase6PendingOutboxCount,
    required this.pendingTableCounts,
    required this.pendingOperationTypeCounts,
    this.lastSafeErrorMessage,
  });

  final int totalPendingOutboxCount;
  final int phase6PendingOutboxCount;
  final List<Phase6OutboxValueCount> pendingTableCounts;
  final List<Phase6OutboxValueCount> pendingOperationTypeCounts;
  final String? lastSafeErrorMessage;
}

final class Phase6OutboxValueCount {
  const Phase6OutboxValueCount({required this.value, required this.count});

  final String value;
  final int count;

  String get label => '$value ($count)';
}

final class Phase6ManualPushResult {
  const Phase6ManualPushResult({
    required this.status,
    required this.acceptedCount,
    required this.rejectedCount,
    required this.conflictCount,
    this.errorMessage,
  });

  factory Phase6ManualPushResult.fromRunResult(SyncPushRunResult result) {
    return Phase6ManualPushResult(
      status: result.status,
      acceptedCount: result.acceptedCount,
      rejectedCount: result.rejectedCount,
      conflictCount: result.conflictCount,
      errorMessage: result.errorMessage,
    );
  }

  final SyncPushRunStatus status;
  final int acceptedCount;
  final int rejectedCount;
  final int conflictCount;
  final String? errorMessage;

  String get summary {
    return switch (status) {
      SyncPushRunStatus.skippedOffline => 'Skipped: offline',
      SyncPushRunStatus.skippedNoAuth => 'Skipped: no auth',
      SyncPushRunStatus.skippedNoDeviceId => 'Skipped: no device ID',
      SyncPushRunStatus.skippedStaleAccount => 'Skipped: account changed',
      SyncPushRunStatus.noOp =>
        'No Phase 6-supported pending operations to push.',
      SyncPushRunStatus.pushed =>
        'Accepted $acceptedCount, rejected $rejectedCount, conflicts $conflictCount',
      SyncPushRunStatus.failed =>
        'Push failed${errorMessage == null ? '' : ': $errorMessage'}',
    };
  }
}

final class Phase7ManualPullResult {
  const Phase7ManualPullResult({
    required this.status,
    required this.changeCount,
    this.serverCursor,
    this.errorMessage,
  });

  factory Phase7ManualPullResult.fromRunResult(SyncPullRunResult result) {
    return Phase7ManualPullResult(
      status: result.status,
      changeCount: result.changeCount,
      serverCursor: result.serverCursor,
      errorMessage: result.errorMessage,
    );
  }

  final SyncPullRunStatus status;
  final int changeCount;
  final String? serverCursor;
  final String? errorMessage;

  String get summary {
    return switch (status) {
      SyncPullRunStatus.skippedOffline => 'Skipped: offline',
      SyncPullRunStatus.skippedNoAuth => 'Skipped: no auth',
      SyncPullRunStatus.skippedNoDeviceId => 'Skipped: no device ID',
      SyncPullRunStatus.skippedStaleAccount => 'Skipped: account changed',
      SyncPullRunStatus.noOp => 'No Phase 7 changes to pull',
      SyncPullRunStatus.pulled => 'Pulled $changeCount remote changes',
      SyncPullRunStatus.failed =>
        'Pull failed${errorMessage == null ? '' : ': $errorMessage'}',
    };
  }
}

class Phase6ManualPushController extends AsyncNotifier<Phase6ManualPushState> {
  @override
  Future<Phase6ManualPushState> build() {
    // Watch authentication state changes to refresh identity (user ID / device ID)
    ref.watch(authNotifierProvider);

    final database = ref.watch(appDatabaseProvider);

    // Watch outbox changes reactively
    final outboxSubscription = database
        .select(database.syncOutbox)
        .watch()
        .listen((_) {
          if (state.hasValue && !state.isLoading) {
            _reactiveReload();
          }
        });

    // Watch metadata changes reactively
    final metadataSubscription = database
        .select(database.syncMetadata)
        .watch()
        .listen((_) {
          if (state.hasValue && !state.isLoading) {
            _reactiveReload();
          }
        });

    ref.onDispose(() {
      outboxSubscription.cancel();
      metadataSubscription.cancel();
    });

    return _loadState();
  }

  Future<void> _reactiveReload() async {
    final currentResult = state.asData?.value.lastResult;
    final currentPullResult = state.asData?.value.lastPullResult;
    final currentRestoreEligibilityState =
        state.asData?.value.lastBootstrapRestoreEligibilityState;
    final currentRestoreActionMessage =
        state.asData?.value.lastRestoreActionMessage;

    final refreshed = await _loadState(
      lastResult: currentResult,
      lastPullResult: currentPullResult,
      lastRestoreEligibilityState: currentRestoreEligibilityState,
      lastRestoreActionMessage: currentRestoreActionMessage,
    );
    state = AsyncData(refreshed);
  }

  Future<void> refreshDiagnostics() async {
    final currentResult = state.asData?.value.lastResult;
    final currentPullResult = state.asData?.value.lastPullResult;
    final currentRestoreEligibilityState =
        state.asData?.value.lastBootstrapRestoreEligibilityState;
    final currentRestoreActionMessage =
        state.asData?.value.lastRestoreActionMessage;

    final refreshed = await _loadState(
      lastResult: currentResult,
      lastPullResult: currentPullResult,
      lastRestoreEligibilityState: currentRestoreEligibilityState,
      lastRestoreActionMessage: currentRestoreActionMessage,
    );
    state = AsyncData(refreshed);
  }

  Future<void> forcePush() async {
    state = const AsyncLoading<Phase6ManualPushState>();

    Phase6ManualPushResult? pushResult;
    try {
      final metadataDao = ref.read(syncMetadataDaoProvider);
      final now = DateTime.now().toUtc();
      await metadataDao.setValue(
        SyncMetadataKeys.lastPushAt,
        now.toIso8601String(),
      );

      final result = await ref.read(syncRunPushOnceProvider)();
      pushResult = Phase6ManualPushResult.fromRunResult(result);

      if (_isSuccessful(result.status)) {
        await metadataDao.setValue(
          SyncMetadataKeys.lastPushSuccessAt,
          now.toIso8601String(),
        );
        await metadataDao.setValue(
          SyncMetadataKeys.lastSyncSuccessAt,
          now.toIso8601String(),
        );
      }
    } on Object catch (error) {
      pushResult = Phase6ManualPushResult(
        status: SyncPushRunStatus.failed,
        acceptedCount: 0,
        rejectedCount: 0,
        conflictCount: 0,
        errorMessage: error.toString(),
      );
    } finally {
      final refreshed = await _loadState(
        lastResult: pushResult,
        lastPullResult: state.asData?.value.lastPullResult,
      );
      state = AsyncData(refreshed);
    }
  }

  Future<void> forcePull() async {
    state = const AsyncLoading<Phase6ManualPushState>();

    Phase7ManualPullResult? pullResult;
    try {
      final metadataDao = ref.read(syncMetadataDaoProvider);
      final now = DateTime.now().toUtc();
      await metadataDao.setValue(
        SyncMetadataKeys.lastPullAt,
        now.toIso8601String(),
      );

      final result = await ref.read(syncRunPullOnceProvider)();
      pullResult = Phase7ManualPullResult.fromRunResult(result);

      if (_isPullSuccessful(result.status)) {
        await metadataDao.setValue(
          SyncMetadataKeys.lastPullSuccessAt,
          now.toIso8601String(),
        );
        await metadataDao.setValue(
          SyncMetadataKeys.lastSyncSuccessAt,
          now.toIso8601String(),
        );
      }
    } on Object catch (error) {
      pullResult = Phase7ManualPullResult(
        status: SyncPullRunStatus.failed,
        changeCount: 0,
        errorMessage: error.toString(),
      );
    } finally {
      final refreshed = await _loadState(
        lastResult: state.asData?.value.lastResult,
        lastPullResult: pullResult,
      );
      state = AsyncData(refreshed);
    }
  }

  Future<void> forceSync() async {
    state = const AsyncLoading<Phase6ManualPushState>();

    Phase6ManualPushResult? pushResult;
    Phase7ManualPullResult? pullResult;
    try {
      final metadataDao = ref.read(syncMetadataDaoProvider);
      final now = DateTime.now().toUtc();
      await metadataDao.setValue(
        SyncMetadataKeys.lastPushAt,
        now.toIso8601String(),
      );

      final pushRunResult = await ref.read(syncRunPushOnceProvider)();
      pushResult = Phase6ManualPushResult.fromRunResult(pushRunResult);

      final afterPush = DateTime.now().toUtc();
      await metadataDao.setValue(
        SyncMetadataKeys.lastPullAt,
        afterPush.toIso8601String(),
      );
      final pullRunResult = await ref.read(syncRunPullOnceProvider)();
      pullResult = Phase7ManualPullResult.fromRunResult(pullRunResult);
      final successAt = DateTime.now().toUtc();

      if (_isSuccessful(pushRunResult.status)) {
        await metadataDao.setValue(
          SyncMetadataKeys.lastPushSuccessAt,
          successAt.toIso8601String(),
        );
      }
      if (_isPullSuccessful(pullRunResult.status)) {
        await metadataDao.setValue(
          SyncMetadataKeys.lastPullSuccessAt,
          successAt.toIso8601String(),
        );
      }
      if (_isSuccessful(pushRunResult.status) &&
          _isPullSuccessful(pullRunResult.status)) {
        await metadataDao.setValue(
          SyncMetadataKeys.lastSyncSuccessAt,
          successAt.toIso8601String(),
        );
      }
    } on Object catch (error) {
      pushResult ??= Phase6ManualPushResult(
        status: SyncPushRunStatus.failed,
        acceptedCount: 0,
        rejectedCount: 0,
        conflictCount: 0,
        errorMessage: error.toString(),
      );
      pullResult ??= Phase7ManualPullResult(
        status: SyncPullRunStatus.failed,
        changeCount: 0,
        errorMessage: error.toString(),
      );
    } finally {
      final refreshed = await _loadState(
        lastResult: pushResult,
        lastPullResult: pullResult,
      );
      state = AsyncData(refreshed);
    }
  }

  Future<void> forceBootstrapRestore() async {
    if (!kDebugMode) return;

    state = const AsyncLoading<Phase6ManualPushState>();
    String? message;
    String? eligibilityState;
    try {
      final userId = await _debugSignedInUserId();
      if (userId == null) {
        message = 'Refused bootstrap restore: no signed-in user ID available.';
        return;
      }

      final decision = await ref
          .read(bootstrapRestoreGateProvider)
          .evaluate(signedInUserId: userId);
      if (!decision.shouldRunBootstrapRestore || !decision.freshLocalDatabase) {
        eligibilityState = decision.state.name;
        message =
            'Refused bootstrap restore: ${decision.state.name}. '
            'Debug force restore only runs on a fresh local database.';
        return;
      }

      final result = await ref
          .read(syncStartupCoordinatorProvider)
          .handleSuccessfulLogin(userId: userId);
      eligibilityState = result.eligibilityState.name;
      message = 'Bootstrap restore path completed: ${result.status.name}.';
    } on Object catch (error) {
      message =
          'Bootstrap restore diagnostic failed: ${_safeErrorMessage(error.toString())}';
    } finally {
      final refreshed = await _loadState(
        lastRestoreEligibilityState: eligibilityState,
        lastRestoreActionMessage: message,
      );
      state = AsyncData(refreshed);
    }
  }

  Future<void> runRestoreEligibilityCheck() async {
    if (!kDebugMode) return;

    state = const AsyncLoading<Phase6ManualPushState>();
    String? message;
    String? eligibilityState;
    try {
      final userId = await _debugSignedInUserId();
      if (userId == null) {
        message = 'Restore eligibility unavailable: no signed-in user ID.';
        return;
      }

      final decision = await ref
          .read(bootstrapRestoreGateProvider)
          .evaluate(signedInUserId: userId);
      eligibilityState = decision.state.name;
      message =
          'Restore eligibility: ${decision.state.name} '
          '(signed-in rows ${decision.signedInUserRowCount}, '
          'other-user rows ${decision.otherUserRowCount}, '
          'anonymous rows ${decision.anonymousUserDataRowCount}, '
          'unsynced outbox ${decision.unsyncedOutboxCount}).';
    } on Object catch (error) {
      message =
          'Restore eligibility failed: ${_safeErrorMessage(error.toString())}';
    } finally {
      final refreshed = await _loadState(
        lastRestoreEligibilityState: eligibilityState,
        lastRestoreActionMessage: message,
      );
      state = AsyncData(refreshed);
    }
  }

  Future<int> clearFailedOutboxRows() async {
    if (!kDebugMode) return 0;
    final dao = ref.read(syncOutboxDaoProvider);
    final count = await dao.deletePermanentlyFailedOperations();
    return count;
  }

  Future<void> clearRestoreMetadataOnly() async {
    if (!kDebugMode) return;

    state = const AsyncLoading<Phase6ManualPushState>();
    String? message;
    try {
      final metadataDao = ref.read(syncMetadataDaoProvider);
      for (final key in _restoreMetadataOnlyKeys) {
        await metadataDao.removeValue(key);
      }
      message =
          'Dangerous debug action completed: restore metadata only cleared.';
    } on Object catch (error) {
      message =
          'Clear restore metadata failed: ${_safeErrorMessage(error.toString())}';
    } finally {
      final refreshed = await _loadState(lastRestoreActionMessage: message);
      state = AsyncData(refreshed);
    }
  }

  Future<String> exportRestoreDiagnostics() async {
    final current = await _loadState();
    final safeExport = <String, Object?>{
      'lastFullRestoreAt': current.lastFullRestoreAt?.toUtc().toIso8601String(),
      'lastBootstrapRestoreStatus': current.lastBootstrapRestoreStatus,
      'lastBootstrapRestoreError': current.lastBootstrapRestoreError,
      'lastBootstrapRestoreEligibilityState':
          current.lastBootstrapRestoreEligibilityState,
      'lastBootstrapTableCounts': current.bootstrapTableCounts.toJson(),
      'lastPullCursorExists': current.lastPullCursorExists,
      'currentUserId': current.currentUserId,
      'deviceId': current.deviceId,
      'pendingOutboxCount': current.diagnostics.totalPendingOutboxCount,
      'conflictCount': current.counts.conflict,
      'pushBatchSize': current.pushBatchSize,
      'lastPushedBatchCount': current.lastPushedBatchCount,
      'totalPushedOperations': current.totalPushedOperations,
      'lastPullPageCount': current.lastPullPageCount,
      'lastBootstrapRestoredTable': current.lastBootstrapRestoredTable,
      'lastBootstrapRestoredRowCount': current.lastBootstrapRestoredRowCount,
      'lastSyncDurationMs': current.lastSyncDurationMs,
      'staleSyncingRecoveredCount': current.staleSyncingRecoveredCount,
    };
    return const JsonEncoder.withIndent('  ').convert(safeExport);
  }

  Future<Phase6ManualPushState> _loadState({
    Phase6ManualPushResult? lastResult,
    Phase7ManualPullResult? lastPullResult,
    String? lastRestoreEligibilityState,
    String? lastRestoreActionMessage,
  }) async {
    final metadataDao = ref.read(syncMetadataDaoProvider);
    final lastPullCursor = await metadataDao.getValue(
      SyncMetadataKeys.lastPullCursor,
    );
    final appSettingsCount = await metadataDao.getValue(
      SyncMetadataKeys.lastBootstrapAppSettingsCount,
    );
    final trackerCategoriesCount = await metadataDao.getValue(
      SyncMetadataKeys.lastBootstrapTrackerCategoriesCount,
    );
    final trackerItemsCount = await metadataDao.getValue(
      SyncMetadataKeys.lastBootstrapTrackerItemsCount,
    );
    return Phase6ManualPushState(
      counts: await _loadCounts(),
      diagnostics: await _loadDiagnostics(lastResult: lastResult),
      lastPushAttemptAt: _parseMetadataTime(
        await metadataDao.getValue(SyncMetadataKeys.lastPushAt),
      ),
      lastPullAttemptAt: _parseMetadataTime(
        await metadataDao.getValue(SyncMetadataKeys.lastPullAt),
      ),
      lastPushSuccessAt: _parseMetadataTime(
        await metadataDao.getValue(SyncMetadataKeys.lastPushSuccessAt),
      ),
      lastPullSuccessAt: _parseMetadataTime(
        await metadataDao.getValue(SyncMetadataKeys.lastPullSuccessAt),
      ),
      lastSyncSuccessAt: _parseMetadataTime(
        await metadataDao.getValue(SyncMetadataKeys.lastSyncSuccessAt),
      ),
      lastFullRestoreAt: _parseMetadataTime(
        await metadataDao.getValue(SyncMetadataKeys.lastFullRestoreAt),
      ),
      lastBootstrapRestoreStatus: _blankToNull(
        await metadataDao.getValue(SyncMetadataKeys.lastBootstrapRestoreStatus),
      ),
      lastBootstrapRestoreError: _safeErrorMessage(
        await metadataDao.getValue(SyncMetadataKeys.lastBootstrapRestoreError),
      ),
      lastBootstrapRestoreEligibilityState:
          lastRestoreEligibilityState ??
          _blankToNull(
            await metadataDao.getValue(
              SyncMetadataKeys.lastBootstrapRestoreState,
            ),
          ) ??
          state.asData?.value.lastBootstrapRestoreEligibilityState,
      lastRestoreActionMessage:
          lastRestoreActionMessage ??
          state.asData?.value.lastRestoreActionMessage,
      lastPullCursor: lastPullCursor,
      lastPullCursorExists: _blankToNull(lastPullCursor) != null,
      currentUserId:
          _blankToNull(
            await metadataDao.getValue(SyncMetadataKeys.currentUserId),
          ) ??
          _blankToNull(ref.read(authRepositoryProvider).currentUser?.id),
      deviceId: _blankToNull(
        await metadataDao.getValue(SyncMetadataKeys.deviceId),
      ),
      bootstrapTableCounts: Phase8BootstrapTableCounts(
        appSettings: _parseMetadataInt(appSettingsCount),
        trackerCategories: _parseMetadataInt(trackerCategoriesCount),
        trackerItems: _parseMetadataInt(trackerItemsCount),
      ),
      lastResult: lastResult ?? state.asData?.value.lastResult,
      lastPullResult: lastPullResult ?? state.asData?.value.lastPullResult,
      pushBatchSize: ref.read(syncBatcherProvider).batchSize,
      lastPushedBatchCount: _parseMetadataIntOrNull(
        await metadataDao.getValue(SyncMetadataKeys.lastPushBatchCount),
      ),
      totalPushedOperations: _parseMetadataIntOrNull(
        await metadataDao.getValue(SyncMetadataKeys.lastPushedOperationsCount),
      ),
      lastPullPageCount: _parseMetadataIntOrNull(
        await metadataDao.getValue(SyncMetadataKeys.lastPullPageCount),
      ),
      lastBootstrapRestoredTable: _blankToNull(
        await metadataDao.getValue(SyncMetadataKeys.lastBootstrapRestoredTable),
      ),
      lastBootstrapRestoredRowCount: _parseMetadataIntOrNull(
        await metadataDao.getValue(
          SyncMetadataKeys.lastBootstrapRestoredRowCount,
        ),
      ),
      lastSyncDurationMs: _blankToNull(
        await metadataDao.getValue(SyncMetadataKeys.lastSyncDurationMs),
      ),
      staleSyncingRecoveredCount: _parseMetadataIntOrNull(
        await metadataDao.getValue(
          SyncMetadataKeys.lastStaleSyncingRecoveredCount,
        ),
      ),
      lastAutoSyncStatus: _blankToNull(
        await metadataDao.getValue(SyncMetadataKeys.lastAutoSyncStatus),
      ),
      lastAutoSyncError: _safeErrorMessage(
        await metadataDao.getValue(SyncMetadataKeys.lastAutoSyncError),
      ),
    );
  }

  Future<Phase6SyncDiagnostics> _loadDiagnostics({
    Phase6ManualPushResult? lastResult,
  }) async {
    final database = ref.read(appDatabaseProvider);
    final pendingRows = await (database.select(
      database.syncOutbox,
    )..where((row) => row.status.equals(SyncOutboxStatuses.pending))).get();
    final latestErrorRow =
        await (database.select(database.syncOutbox)
              ..where((row) => row.errorMessage.isNotNull())
              ..orderBy([
                (row) => OrderingTerm(
                  expression: row.lastAttemptAt,
                  mode: OrderingMode.desc,
                  nulls: NullsOrder.last,
                ),
                (row) => OrderingTerm.desc(row.createdAt),
              ])
              ..limit(1))
            .getSingleOrNull();

    return Phase6SyncDiagnostics(
      totalPendingOutboxCount: pendingRows.length,
      phase6PendingOutboxCount: pendingRows
          .where((row) => Phase6SyncTables.isAllowed(row.recordTableName))
          .length,
      pendingTableCounts: _countValues(
        pendingRows.map((row) => row.recordTableName),
      ),
      pendingOperationTypeCounts: _countValues(
        pendingRows.map((row) => row.operationType),
      ),
      lastSafeErrorMessage: _safeErrorMessage(
        lastResult?.errorMessage ?? latestErrorRow?.errorMessage,
      ),
    );
  }

  Future<Phase6OutboxCounts> _loadCounts() async {
    final database = ref.read(appDatabaseProvider);
    return Phase6OutboxCounts(
      pending: await _countOutboxStatus(database, SyncOutboxStatuses.pending),
      failed: await _countOutboxStatus(database, SyncOutboxStatuses.failed),
      conflict: await _countOutboxStatus(database, SyncOutboxStatuses.conflict),
    );
  }

  Future<int> _countOutboxStatus(AppDatabase database, String status) async {
    final count = database.syncOutbox.id.count();
    final query = database.selectOnly(database.syncOutbox)
      ..addColumns([count])
      ..where(
        database.syncOutbox.recordTableName.isIn(Phase6SyncTables.allowed) &
            database.syncOutbox.status.equals(status),
      );
    final row = await query.getSingle();
    return row.read(count) ?? 0;
  }

  bool _isSuccessful(SyncPushRunStatus status) {
    return status == SyncPushRunStatus.pushed ||
        status == SyncPushRunStatus.noOp;
  }

  bool _isPullSuccessful(SyncPullRunStatus status) {
    return status == SyncPullRunStatus.pulled ||
        status == SyncPullRunStatus.noOp;
  }

  DateTime? _parseMetadataTime(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return DateTime.tryParse(value)?.toLocal();
  }

  int _parseMetadataInt(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return 0;
    return int.tryParse(trimmed) ?? 0;
  }

  int? _parseMetadataIntOrNull(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return int.tryParse(trimmed);
  }

  Future<String?> _debugSignedInUserId() async {
    final currentAuthUserId = ref.read(authRepositoryProvider).currentUser?.id;
    final authUserId = _blankToNull(currentAuthUserId);
    if (authUserId != null) return authUserId;
    return _blankToNull(
      await ref
          .read(syncMetadataDaoProvider)
          .getValue(SyncMetadataKeys.currentUserId),
    );
  }

  List<Phase6OutboxValueCount> _countValues(Iterable<String> values) {
    final counts = <String, int>{};
    for (final value in values) {
      counts[value] = (counts[value] ?? 0) + 1;
    }

    final entries = counts.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return [
      for (final entry in entries)
        Phase6OutboxValueCount(value: entry.key, count: entry.value),
    ];
  }

  String? _safeErrorMessage(String? message) {
    final trimmed = message?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    final redacted = LogSanitizer.sanitizeString(trimmed);
    const maxLength = 180;
    if (redacted.length <= maxLength) return redacted;
    return '${redacted.substring(0, maxLength)}...';
  }
}

const _restoreMetadataOnlyKeys = {
  SyncMetadataKeys.lastFullRestoreAt,
  SyncMetadataKeys.bootstrapRestorePending,
  SyncMetadataKeys.lastBootstrapRestoreError,
  SyncMetadataKeys.lastBootstrapRestoreState,
  SyncMetadataKeys.lastBootstrapRestoreStatus,
  SyncMetadataKeys.lastBootstrapAppSettingsCount,
  SyncMetadataKeys.lastBootstrapTrackerCategoriesCount,
  SyncMetadataKeys.lastBootstrapTrackerItemsCount,
};

String? _blankToNull(String? value) {
  final trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  return trimmed;
}

final class _UnavailableSyncPushClient implements SyncPushClient {
  const _UnavailableSyncPushClient();

  @override
  Future<SyncPushResponse> push(SyncPushRequest request) {
    throw const SyncPushAuthException(
      'Supabase is not configured for push sync.',
    );
  }
}

final class _UnavailableSyncPullClient implements SyncPullClient {
  const _UnavailableSyncPullClient();

  @override
  Future<SyncPullResponse> pull(SyncPullRequest request) {
    throw const SyncPullAuthException(
      'Supabase is not configured for pull sync.',
    );
  }
}
