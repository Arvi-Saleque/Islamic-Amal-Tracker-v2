import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../src/core/database/database_enums.dart';
import '../../../src/core/sync/sync_metadata_dao.dart';
import '../../restore/application/bootstrap_restore_client_provider.dart';
import '../../restore/application/bootstrap_restore_gate.dart';
import '../../restore/application/post_restore_rebuilder_provider.dart';
import '../../restore/domain/bootstrap_restore_client.dart';
import '../../restore/domain/bootstrap_restore_models.dart';
import '../../restore/domain/post_restore_rebuilder.dart';
import '../data/bootstrap_restore_applicator.dart';
import '../data/sync_metadata_repository.dart';
import 'phase6_manual_push_controller.dart';
import 'sync_connectivity_checker.dart';
import 'sync_engine.dart';
import '../../utils/log_sanitizer.dart';
import 'app_sync_service.dart';

final syncStartupCoordinatorProvider = Provider<SyncStartupCoordinatorContract>(
  (ref) {
    ref.watch(appSyncServiceProvider);
    final coordinator = SyncStartupCoordinator(
      metadataRepository: ref.watch(syncMetadataRepositoryProvider),
      metadataDao: ref.watch(syncMetadataDaoProvider),
      restoreGate: ref.watch(bootstrapRestoreGateProvider),
      restoreClient: ref.watch(bootstrapRestoreClientProvider),
      restoreApplicator: ref.watch(bootstrapRestoreApplicatorProvider),
      connectivityChecker: ref.watch(syncConnectivityCheckerProvider),
      pushRunner: ref.watch(syncRunPushOnceProvider),
      pullRunner: ref.watch(syncRunPullOnceProvider),
      postRestoreRebuilder: ref.watch(postRestoreRebuilderProvider),
      onlineEvents: Connectivity().onConnectivityChanged
          .where(
            (results) =>
                results.any((result) => result != ConnectivityResult.none),
          )
          .map((_) {}),
    );
    ref.onDispose(coordinator.dispose);
    return coordinator;
  },
);

abstract interface class SyncStartupCoordinatorContract {
  bool get isBootstrapRestoreRunning;

  Future<SyncStartupResult> handleSuccessfulLogin({
    required String userId,
    int schemaVersion,
  });
}

enum SyncStartupStatus {
  bootstrapRestored,
  bootstrapRestorePendingOffline,
  normalPullRan,
  normalSyncFailed,
  normalPullSkippedOffline,
  differentUserLocalDataExists,
  localUnsyncedAnonymousDataExists,
  bootstrapRestoreFailed,
}

final class SyncStartupResult {
  const SyncStartupResult({
    required this.status,
    required this.eligibilityState,
    this.pullResult,
    this.errorMessage,
  });

  final SyncStartupStatus status;
  final BootstrapRestoreEligibilityState eligibilityState;
  final SyncPullRunResult? pullResult;
  final String? errorMessage;
}

final class SyncStartupCoordinator implements SyncStartupCoordinatorContract {
  SyncStartupCoordinator({
    required SyncMetadataRepository metadataRepository,
    required SyncMetadataDao metadataDao,
    required BootstrapRestoreGate restoreGate,
    required BootstrapRestoreClient restoreClient,
    required BootstrapRestoreApplicator restoreApplicator,
    required SyncConnectivityChecker connectivityChecker,
    required Future<SyncPushRunResult> Function() pushRunner,
    required Future<SyncPullRunResult> Function() pullRunner,
    required PostRestoreRebuilder postRestoreRebuilder,
    Stream<void>? onlineEvents,
  }) : _metadataRepository = metadataRepository,
       _metadataDao = metadataDao,
       _restoreGate = restoreGate,
       _restoreClient = restoreClient,
       _restoreApplicator = restoreApplicator,
       _connectivityChecker = connectivityChecker,
       _pushRunner = pushRunner,
       _pullRunner = pullRunner,
       _postRestoreRebuilder = postRestoreRebuilder,
       _onlineEvents = onlineEvents ?? const Stream<void>.empty();

  final SyncMetadataRepository _metadataRepository;
  final SyncMetadataDao _metadataDao;
  final BootstrapRestoreGate _restoreGate;
  final BootstrapRestoreClient _restoreClient;
  final BootstrapRestoreApplicator _restoreApplicator;
  final SyncConnectivityChecker _connectivityChecker;
  final Future<SyncPushRunResult> Function() _pushRunner;
  final Future<SyncPullRunResult> Function() _pullRunner;
  final PostRestoreRebuilder _postRestoreRebuilder;
  final Stream<void> _onlineEvents;

  Future<SyncStartupResult>? _running;
  StreamSubscription<void>? _onlineSubscription;
  bool _isBootstrapRestoreRunning = false;

  @override
  bool get isBootstrapRestoreRunning => _isBootstrapRestoreRunning;

  @override
  Future<SyncStartupResult> handleSuccessfulLogin({
    required String userId,
    // 2: the day planner tables are restored too (migration 0060);
    // 3: goals and tasks as well (migration 0062);
    // 4: weekly reviews as well (migration 0063);
    // 5: focus sessions as well (migration 0064).
    int schemaVersion = 5,
  }) {
    final existing = _running;
    if (existing != null) return existing;

    final future = _handleSuccessfulLogin(
      userId: userId,
      schemaVersion: schemaVersion,
    );
    _running = future;
    future.whenComplete(() {
      if (identical(_running, future)) {
        _running = null;
      }
    });
    return future;
  }

  Future<SyncStartupResult> _handleSuccessfulLogin({
    required String userId,
    required int schemaVersion,
  }) async {
    final deviceId = await _metadataRepository.ensureDeviceId();
    final decision = await _restoreGate.evaluate(signedInUserId: userId);
    await _writeState(decision.state.name);

    return switch (decision.state) {
      BootstrapRestoreEligibilityState.freshLocalDatabase =>
        _runBootstrapRestore(
          userId: userId,
          deviceId: deviceId,
          schemaVersion: schemaVersion,
          decision: decision,
        ),
      BootstrapRestoreEligibilityState.sameUserAlreadyRestored ||
      BootstrapRestoreEligibilityState.sameUserNeedsNormalPull =>
        _runNormalPull(decision),
      BootstrapRestoreEligibilityState.differentUserLocalDataExists => _blocked(
        SyncStartupStatus.differentUserLocalDataExists,
        decision,
        'Local data belongs to a different cloud account.',
      ),
      BootstrapRestoreEligibilityState.localUnsyncedAnonymousDataExists =>
        _blocked(
          SyncStartupStatus.localUnsyncedAnonymousDataExists,
          decision,
          'Local unsynced anonymous data must use the adoption flow.',
        ),
    };
  }

  Future<SyncStartupResult> _runBootstrapRestore({
    required String userId,
    required String deviceId,
    required int schemaVersion,
    required BootstrapRestoreDecision decision,
  }) async {
    if (!await _connectivityChecker.isOnline()) {
      await _metadataRepository.setCurrentUserId(userId);
      await _writePendingRestore(true);
      _schedulePendingBootstrapRetry(
        userId: userId,
        schemaVersion: schemaVersion,
      );
      await _writeStatus(SyncStartupStatus.bootstrapRestorePendingOffline.name);
      return SyncStartupResult(
        status: SyncStartupStatus.bootstrapRestorePendingOffline,
        eligibilityState: decision.state,
      );
    }

    _isBootstrapRestoreRunning = true;
    try {
      await _metadataRepository.setCurrentUserId(userId);
      await _writePendingRestore(false);

      String? snapshotCursor = await _metadataDao.getValue(
        'bootstrap_resume_snapshot_cursor',
      );
      String? sinceCursor = await _metadataDao.getValue(
        'bootstrap_resume_since_cursor',
      );

      int appSettingsCount = 0;
      int trackerCategoriesCount = 0;
      int trackerItemsCount = 0;
      int dailyAmalLogsCount = 0;
      int dhikrItemsCount = 0;
      int dhikrLogsCount = 0;
      int readingItemsCount = 0;
      int readingLogsCount = 0;
      int reflectionLogsCount = 0;
      int duaUserStatesCount = 0;
      int prayerLogsCount = 0;
      int kazaTrackersCount = 0;
      int kazaLogsCount = 0;
      int reminderCategoriesCount = 0;
      int reminderRulesCount = 0;

      final List<Map<String, dynamic>> allAppSettings = [];
      final List<Map<String, dynamic>> allTrackerCategories = [];
      final List<Map<String, dynamic>> allTrackerItems = [];
      final List<Map<String, dynamic>> allDailyAmalLogs = [];
      final List<Map<String, dynamic>> allDhikrItems = [];
      final List<Map<String, dynamic>> allDhikrLogs = [];
      final List<Map<String, dynamic>> allReadingItems = [];
      final List<Map<String, dynamic>> allReadingLogs = [];
      final List<Map<String, dynamic>> allReflectionLogs = [];
      final List<Map<String, dynamic>> allDuaUserStates = [];
      final List<Map<String, dynamic>> allPrayerLogs = [];
      final List<Map<String, dynamic>> allKazaTrackers = [];
      final List<Map<String, dynamic>> allKazaLogs = [];
      final List<Map<String, dynamic>> allReminderCategories = [];
      final List<Map<String, dynamic>> allReminderRules = [];
      final List<Map<String, dynamic>> allLifeCategories = [];
      final List<Map<String, dynamic>> allPlanBlocks = [];
      final List<Map<String, dynamic>> allBlockDayStatuses = [];
      final List<Map<String, dynamic>> allGoals = [];
      final List<Map<String, dynamic>> allGoalMilestones = [];
      final List<Map<String, dynamic>> allPlanTasks = [];
      final List<Map<String, dynamic>> allWeeklyReviews = [];
      final List<Map<String, dynamic>> allFocusSessions = [];

      int pagesFetchedCount = 0;
      while (true) {
        pagesFetchedCount++;
        final response = await _restoreClient.bootstrapRestore(
          deviceId: deviceId,
          schemaVersion: schemaVersion,
          snapshotCursor: snapshotCursor,
          sinceCursor: sinceCursor,
        );

        allAppSettings.addAll(response.tables.appSettings);
        allTrackerCategories.addAll(response.tables.trackerCategories);
        allTrackerItems.addAll(response.tables.trackerItems);
        allDailyAmalLogs.addAll(response.tables.dailyAmalLogs);
        allDhikrItems.addAll(response.tables.dhikrItems);
        allDhikrLogs.addAll(response.tables.dhikrLogs);
        allReadingItems.addAll(response.tables.readingItems);
        allReadingLogs.addAll(response.tables.readingLogs);
        allReflectionLogs.addAll(response.tables.reflectionLogs);
        allDuaUserStates.addAll(response.tables.duaUserStates);
        allPrayerLogs.addAll(response.tables.prayerLogs);
        allKazaTrackers.addAll(response.tables.kazaTrackers);
        allKazaLogs.addAll(response.tables.kazaLogs);
        allReminderCategories.addAll(response.tables.reminderCategories);
        allReminderRules.addAll(response.tables.reminderRules);
        allLifeCategories.addAll(response.tables.lifeCategories);
        allPlanBlocks.addAll(response.tables.planBlocks);
        allBlockDayStatuses.addAll(response.tables.blockDayStatuses);
        allGoals.addAll(response.tables.goals);
        allGoalMilestones.addAll(response.tables.goalMilestones);
        allPlanTasks.addAll(response.tables.planTasks);
        allWeeklyReviews.addAll(response.tables.weeklyReviews);
        allFocusSessions.addAll(response.tables.focusSessions);

        appSettingsCount += response.tables.appSettings.length;
        trackerCategoriesCount += response.tables.trackerCategories.length;
        trackerItemsCount += response.tables.trackerItems.length;
        dailyAmalLogsCount += response.tables.dailyAmalLogs.length;
        dhikrItemsCount += response.tables.dhikrItems.length;
        dhikrLogsCount += response.tables.dhikrLogs.length;
        readingItemsCount += response.tables.readingItems.length;
        readingLogsCount += response.tables.readingLogs.length;
        reflectionLogsCount += response.tables.reflectionLogs.length;
        duaUserStatesCount += response.tables.duaUserStates.length;
        prayerLogsCount += response.tables.prayerLogs.length;
        kazaTrackersCount += response.tables.kazaTrackers.length;
        kazaLogsCount += response.tables.kazaLogs.length;
        reminderCategoriesCount += response.tables.reminderCategories.length;
        reminderRulesCount += response.tables.reminderRules.length;

        snapshotCursor = response.snapshotCursor;
        sinceCursor = response.nextSinceCursor;

        if (!response.hasMore) {
          break;
        }
      }

      final combinedResponse = BootstrapRestoreResponse(
        snapshotCursor: snapshotCursor,
        nextSinceCursor: sinceCursor,
        hasMore: false,
        tables: BootstrapRestoreTables(
          appSettings: allAppSettings,
          trackerCategories: allTrackerCategories,
          trackerItems: allTrackerItems,
          dailyAmalLogs: allDailyAmalLogs,
          dhikrItems: allDhikrItems,
          dhikrLogs: allDhikrLogs,
          readingItems: allReadingItems,
          readingLogs: allReadingLogs,
          reflectionLogs: allReflectionLogs,
          duaUserStates: allDuaUserStates,
          prayerLogs: allPrayerLogs,
          kazaTrackers: allKazaTrackers,
          kazaLogs: allKazaLogs,
          reminderCategories: allReminderCategories,
          reminderRules: allReminderRules,
          lifeCategories: allLifeCategories,
          planBlocks: allPlanBlocks,
          blockDayStatuses: allBlockDayStatuses,
          goals: allGoals,
          goalMilestones: allGoalMilestones,
          planTasks: allPlanTasks,
          weeklyReviews: allWeeklyReviews,
          focusSessions: allFocusSessions,
        ),
      );

      final applyResult = await _restoreApplicator.applyBootstrapRestore(
        response: combinedResponse,
        userId: userId,
        deviceId: deviceId,
        clearLocalDatabase: true,
      );

      final fetchedRowsMap = {
        'app_settings': appSettingsCount,
        'tracker_categories': trackerCategoriesCount,
        'tracker_items': trackerItemsCount,
        'daily_amal_logs': dailyAmalLogsCount,
        'dhikr_items': dhikrItemsCount,
        'dhikr_logs': dhikrLogsCount,
        'reading_items': readingItemsCount,
        'reading_logs': readingLogsCount,
        'reflection_logs': reflectionLogsCount,
        'dua_user_states': duaUserStatesCount,
        'prayer_logs': prayerLogsCount,
        'kaza_trackers': kazaTrackersCount,
        'kaza_logs': kazaLogsCount,
        'reminder_categories': reminderCategoriesCount,
        'reminder_rules': reminderRulesCount,
        'life_categories': allLifeCategories.length,
        'plan_blocks': allPlanBlocks.length,
        'block_day_statuses': allBlockDayStatuses.length,
        'goals': allGoals.length,
        'goal_milestones': allGoalMilestones.length,
        'plan_tasks': allPlanTasks.length,
        'weekly_reviews': allWeeklyReviews.length,
        'focus_sessions': allFocusSessions.length,
      };

      await _metadataDao.setValue(
        SyncMetadataKeys.bootstrapAuditPagesFetched,
        '$pagesFetchedCount',
      );
      await _metadataDao.setValue(
        SyncMetadataKeys.bootstrapAuditRowsFetchedJson,
        jsonEncode(fetchedRowsMap),
      );
      await _metadataDao.setValue(
        SyncMetadataKeys.bootstrapAuditRowsAppliedJson,
        jsonEncode(applyResult.appliedRowsPerTable),
      );
      await _metadataDao.setValue(
        SyncMetadataKeys.bootstrapAuditRowsFailedJson,
        jsonEncode(applyResult.failedRowsPerTable),
      );

      await _restoreApplicator.finalizeBootstrapRestore(
        userId: userId,
        deviceId: deviceId,
        snapshotCursor: snapshotCursor,
        appSettingsCount: appSettingsCount,
        trackerCategoriesCount: trackerCategoriesCount,
        trackerItemsCount: trackerItemsCount,
        dailyAmalLogsCount: dailyAmalLogsCount,
        dhikrItemsCount: dhikrItemsCount,
        dhikrLogsCount: dhikrLogsCount,
        readingItemsCount: readingItemsCount,
        readingLogsCount: readingLogsCount,
        reflectionLogsCount: reflectionLogsCount,
        duaUserStatesCount: duaUserStatesCount,
        prayerLogsCount: prayerLogsCount,
        kazaTrackersCount: kazaTrackersCount,
        kazaLogsCount: kazaLogsCount,
        reminderCategoriesCount: reminderCategoriesCount,
        reminderRulesCount: reminderRulesCount,
      );

      await _postRestoreRebuilder.rebuildAfterBootstrapRestore();
      await _cancelPendingBootstrapRetry();
      await _clearError();
      await _runBestEffortPostRestorePush();
      await _writeStatus(SyncStartupStatus.bootstrapRestored.name);
      return SyncStartupResult(
        status: SyncStartupStatus.bootstrapRestored,
        eligibilityState: decision.state,
      );
    } on Object catch (error) {
      final message = _safeErrorMessage(error);
      debugPrint('BOOTSTRAP RESTORE FAILED: $message');
      await _writeError(message);
      await _writeStatus(SyncStartupStatus.bootstrapRestoreFailed.name);
      return SyncStartupResult(
        status: SyncStartupStatus.bootstrapRestoreFailed,
        eligibilityState: decision.state,
        errorMessage: message,
      );
    } finally {
      _isBootstrapRestoreRunning = false;
    }
  }

  Future<SyncStartupResult> _runNormalPull(
    BootstrapRestoreDecision decision,
  ) async {
    if (!await _connectivityChecker.isOnline()) {
      await _writeStatus(SyncStartupStatus.normalPullSkippedOffline.name);
      return SyncStartupResult(
        status: SyncStartupStatus.normalPullSkippedOffline,
        eligibilityState: decision.state,
      );
    }

    SyncPushRunResult pushResult;
    try {
      pushResult = await _pushRunner();
    } on Object catch (error) {
      pushResult = SyncPushRunResult(
        status: SyncPushRunStatus.failed,
        selectedCount: 0,
        acceptedCount: 0,
        conflictCount: 0,
        rejectedCount: 0,
        errorMessage: _safeErrorMessage(error),
      );
    }

    SyncPullRunResult pullResult;
    try {
      pullResult = await _pullRunner();
    } on Object catch (error) {
      pullResult = SyncPullRunResult(
        status: SyncPullRunStatus.failed,
        changeCount: 0,
        errorMessage: _safeErrorMessage(error),
      );
    }

    // Sign-out paused sync: nothing ran and nothing failed. Recording it
    // left "Push/Pull: authentication unavailable" on Cloud backup after
    // the next sign-in (user's phone check 2026-11-22).
    if (pushResult.pausedForSignOut || pullResult.pausedForSignOut) {
      return SyncStartupResult(
        status: SyncStartupStatus.normalPullSkippedOffline,
        eligibilityState: decision.state,
        pullResult: pullResult,
      );
    }

    // Adopted guest data waits for the first full pull; once that pull has
    // merged it, push it right away instead of on the next sync.
    if (pushResult.heldForFirstPull &&
        (pullResult.status == SyncPullRunStatus.pulled ||
            pullResult.status == SyncPullRunStatus.noOp)) {
      try {
        pushResult = await _pushRunner();
      } on Object catch (error) {
        pushResult = SyncPushRunResult(
          status: SyncPushRunStatus.failed,
          selectedCount: 0,
          acceptedCount: 0,
          conflictCount: 0,
          rejectedCount: 0,
          errorMessage: _safeErrorMessage(error),
        );
      }
    }

    final errorMessage = _normalSyncErrorMessage(pushResult, pullResult);
    final status = _normalSyncStatus(pushResult, pullResult);
    if (errorMessage != null) {
      await _writeError(errorMessage);
    } else {
      await _clearError();
    }

    await _writeStatus(status.name);
    return SyncStartupResult(
      status: status,
      eligibilityState: decision.state,
      pullResult: pullResult,
      errorMessage: errorMessage,
    );
  }

  SyncStartupStatus _normalSyncStatus(
    SyncPushRunResult pushResult,
    SyncPullRunResult pullResult,
  ) {
    if (_isPushFailure(pushResult.status) ||
        _isPullFailure(pullResult.status)) {
      return SyncStartupStatus.normalSyncFailed;
    }
    if (pushResult.status == SyncPushRunStatus.skippedOffline ||
        pullResult.status == SyncPullRunStatus.skippedOffline) {
      return SyncStartupStatus.normalPullSkippedOffline;
    }
    return SyncStartupStatus.normalPullRan;
  }

  bool _isPushFailure(SyncPushRunStatus status) {
    return status == SyncPushRunStatus.failed ||
        status == SyncPushRunStatus.skippedNoAuth ||
        status == SyncPushRunStatus.skippedNoDeviceId;
  }

  bool _isPullFailure(SyncPullRunStatus status) {
    return status == SyncPullRunStatus.failed ||
        status == SyncPullRunStatus.skippedNoAuth ||
        status == SyncPullRunStatus.skippedNoDeviceId;
  }

  String? _normalSyncErrorMessage(
    SyncPushRunResult pushResult,
    SyncPullRunResult pullResult,
  ) {
    if (!_isPushFailure(pushResult.status) &&
        !_isPullFailure(pullResult.status)) {
      return null;
    }

    final messages = <String>[
      if (_isPushFailure(pushResult.status))
        'Push: ${pushResult.errorMessage ?? _pushFailureLabel(pushResult.status)}',
      if (_isPullFailure(pullResult.status))
        'Pull: ${pullResult.errorMessage ?? _pullFailureLabel(pullResult.status)}',
    ];
    return _safeErrorMessage(messages.join(' '));
  }

  String _pushFailureLabel(SyncPushRunStatus status) {
    return switch (status) {
      SyncPushRunStatus.skippedNoAuth => 'authentication unavailable',
      SyncPushRunStatus.skippedNoDeviceId => 'device identity unavailable',
      _ => 'cloud sync failed',
    };
  }

  String _pullFailureLabel(SyncPullRunStatus status) {
    return switch (status) {
      SyncPullRunStatus.skippedNoAuth => 'authentication unavailable',
      SyncPullRunStatus.skippedNoDeviceId => 'device identity unavailable',
      _ => 'cloud sync failed',
    };
  }

  Future<SyncStartupResult> _blocked(
    SyncStartupStatus status,
    BootstrapRestoreDecision decision,
    String message,
  ) async {
    await _writeError(message);
    await _writeStatus(status.name);
    return SyncStartupResult(
      status: status,
      eligibilityState: decision.state,
      errorMessage: message,
    );
  }

  Future<void> _runBestEffortPostRestorePush() async {
    try {
      final result = await _pushRunner();
      final errorMessage = result.errorMessage;
      if (errorMessage != null && errorMessage.trim().isNotEmpty) {
        await _writeError(errorMessage);
      }
    } on Object catch (error) {
      await _writeError(_safeErrorMessage(error));
    }
  }

  Future<void> _writePendingRestore(bool isPending) {
    return _metadataDao.setValue(
      SyncMetadataKeys.bootstrapRestorePending,
      isPending ? 'true' : 'false',
    );
  }

  Future<void> _writeState(String state) {
    return _metadataDao.setValue(
      SyncMetadataKeys.lastBootstrapRestoreState,
      state,
    );
  }

  Future<void> _writeStatus(String status) {
    return _metadataDao.setValue(
      SyncMetadataKeys.lastBootstrapRestoreStatus,
      status,
    );
  }

  Future<void> _writeError(String message) {
    return _metadataDao.setValue(
      SyncMetadataKeys.lastBootstrapRestoreError,
      message,
    );
  }

  Future<void> _clearError() {
    return _metadataDao.removeValue(SyncMetadataKeys.lastBootstrapRestoreError);
  }

  void _schedulePendingBootstrapRetry({
    required String userId,
    required int schemaVersion,
  }) {
    if (_onlineSubscription != null) return;
    _onlineSubscription = _onlineEvents.listen((_) {
      unawaited(
        handleSuccessfulLogin(userId: userId, schemaVersion: schemaVersion),
      );
    });
  }

  Future<void> _cancelPendingBootstrapRetry() async {
    await _onlineSubscription?.cancel();
    _onlineSubscription = null;
  }

  String _safeErrorMessage(Object error) {
    if (error is BootstrapRestoreApplyException) {
      final base =
          'BootstrapRestoreApplyException: Restore failed while applying table: ${error.tableName}';
      if (error.originalExceptionMessage != null) {
        final rawCause = error.originalExceptionMessage!;
        final cause = LogSanitizer.sanitizeString(rawCause);
        final safeCause = cause.length > 200
            ? '${cause.substring(0, 197)}...'
            : cause;
        return '$base\nTable: ${error.tableName}\nCause: $safeCause';
      }
      return base;
    }
    final text = error.toString().trim();
    if (text.isEmpty) return 'Bootstrap restore failed.';
    final redacted = LogSanitizer.sanitizeString(text);
    const maxLength = 180;
    if (redacted.length <= maxLength) return redacted;
    return '${redacted.substring(0, maxLength)}...';
  }

  Future<void> dispose() {
    return _cancelPendingBootstrapRetry();
  }
}
