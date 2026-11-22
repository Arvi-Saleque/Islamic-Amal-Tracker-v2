import 'dart:async';
import 'dart:convert';
import 'package:drift/drift.dart' show Value, DoUpdate;

import '../../../src/core/database/app_database.dart';
import '../../../src/core/database/database_enums.dart';
import '../../../src/core/sync/sync_outbox_dao.dart';
import '../../auth/domain/auth_repository.dart';
import '../data/adopted_defaults_merger.dart';
import '../data/phase6_sync_local_applier.dart';
import '../data/phase7_sync_remote_applier.dart';
import '../data/sync_metadata_repository.dart';
import '../domain/sync_limits.dart';
import '../domain/sync_pull_client.dart';
import '../domain/sync_pull_models.dart';
import '../domain/sync_push_client.dart';
import '../domain/sync_push_models.dart';
import '../data/sync_conflict_resolver.dart';
import 'sync_batcher.dart';
import 'sync_account_generation.dart';
import 'sync_connectivity_checker.dart';
import 'sync_retry_policy.dart';
import '../../utils/log_sanitizer.dart';

enum SyncPushRunStatus {
  skippedNoAuth,
  skippedNoDeviceId,
  skippedOffline,
  skippedStaleAccount,
  noOp,
  pushed,
  failed,
}

enum SyncPullRunStatus {
  skippedNoAuth,
  skippedNoDeviceId,
  skippedOffline,
  skippedStaleAccount,
  noOp,
  pulled,
  failed,
}

final class SyncPullRunResult {
  const SyncPullRunResult({
    required this.status,
    required this.changeCount,
    this.serverCursor,
    this.errorMessage,
    this.hasMore = false,
    this.pausedForSignOut = false,
  });

  const SyncPullRunResult.skippedNoAuth()
    : this(
        status: SyncPullRunStatus.skippedNoAuth,
        changeCount: 0,
        hasMore: false,
      );

  /// Not run: sign-out has paused sync. Not a failure to report.
  const SyncPullRunResult.pausedForSignOut()
    : this(
        status: SyncPullRunStatus.skippedNoAuth,
        changeCount: 0,
        hasMore: false,
        pausedForSignOut: true,
      );

  const SyncPullRunResult.skippedNoDeviceId()
    : this(
        status: SyncPullRunStatus.skippedNoDeviceId,
        changeCount: 0,
        hasMore: false,
      );

  const SyncPullRunResult.skippedOffline()
    : this(
        status: SyncPullRunStatus.skippedOffline,
        changeCount: 0,
        hasMore: false,
      );

  const SyncPullRunResult.skippedStaleAccount()
    : this(
        status: SyncPullRunStatus.skippedStaleAccount,
        changeCount: 0,
        hasMore: false,
      );

  const SyncPullRunResult.noOp({required String serverCursor})
    : this(
        status: SyncPullRunStatus.noOp,
        changeCount: 0,
        serverCursor: serverCursor,
        hasMore: false,
      );

  final SyncPullRunStatus status;
  final int changeCount;
  final String? serverCursor;
  final String? errorMessage;
  final bool hasMore;

  /// Skipped because sign-out paused sync ([SyncEngine.pauseForSignOut]).
  final bool pausedForSignOut;

  bool get hasMoreWork => hasMore;
}

final class SyncPushRunResult {
  const SyncPushRunResult({
    required this.status,
    required this.selectedCount,
    required this.acceptedCount,
    required this.conflictCount,
    required this.rejectedCount,
    this.errorMessage,
    this.hasMore = false,
    this.heldForFirstPull = false,
    this.pausedForSignOut = false,
  });

  const SyncPushRunResult.skippedNoAuth()
    : this(
        status: SyncPushRunStatus.skippedNoAuth,
        selectedCount: 0,
        acceptedCount: 0,
        conflictCount: 0,
        rejectedCount: 0,
        hasMore: false,
      );

  /// Not run: sign-out has paused sync. Not a failure to report.
  const SyncPushRunResult.pausedForSignOut()
    : this(
        status: SyncPushRunStatus.skippedNoAuth,
        selectedCount: 0,
        acceptedCount: 0,
        conflictCount: 0,
        rejectedCount: 0,
        hasMore: false,
        pausedForSignOut: true,
      );

  const SyncPushRunResult.skippedNoDeviceId()
    : this(
        status: SyncPushRunStatus.skippedNoDeviceId,
        selectedCount: 0,
        acceptedCount: 0,
        conflictCount: 0,
        rejectedCount: 0,
        hasMore: false,
      );

  const SyncPushRunResult.skippedOffline()
    : this(
        status: SyncPushRunStatus.skippedOffline,
        selectedCount: 0,
        acceptedCount: 0,
        conflictCount: 0,
        rejectedCount: 0,
        hasMore: false,
      );

  const SyncPushRunResult.skippedStaleAccount()
    : this(
        status: SyncPushRunStatus.skippedStaleAccount,
        selectedCount: 0,
        acceptedCount: 0,
        conflictCount: 0,
        rejectedCount: 0,
        hasMore: false,
      );

  const SyncPushRunResult.noOp()
    : this(
        status: SyncPushRunStatus.noOp,
        selectedCount: 0,
        acceptedCount: 0,
        conflictCount: 0,
        rejectedCount: 0,
        hasMore: false,
      );

  /// Nothing was pushed because adopted guest data waits for one full pull
  /// (see [SyncMetadataKeys.pullBeforePushPending]).
  const SyncPushRunResult.heldForFirstPull()
    : this(
        status: SyncPushRunStatus.noOp,
        selectedCount: 0,
        acceptedCount: 0,
        conflictCount: 0,
        rejectedCount: 0,
        hasMore: false,
        heldForFirstPull: true,
      );

  final SyncPushRunStatus status;
  final int selectedCount;
  final int acceptedCount;
  final int conflictCount;
  final int rejectedCount;
  final String? errorMessage;
  final bool hasMore;
  final bool heldForFirstPull;

  /// Skipped because sign-out paused sync ([SyncEngine.pauseForSignOut]).
  final bool pausedForSignOut;

  bool get hasMoreWork => hasMore;
}

final class SyncEngine {
  SyncEngine({
    required AuthRepository authRepository,
    required SyncMetadataRepository metadataRepository,
    required SyncConnectivityChecker connectivityChecker,
    required SyncBatcher batcher,
    required SyncPushClient pushClient,
    required SyncPullClient pullClient,
    required SyncOutboxDao outboxDao,
    required Phase6SyncLocalApplier localApplier,
    required Phase7SyncRemoteApplier remoteApplier,
    required AppDatabase database,
    required SyncConflictResolver conflictResolver,
    required SyncAccountGenerationGuard accountGenerationGuard,
    Future<void> Function(
      List<SyncPullChange> changes,
      bool Function() isCurrent,
    )?
    postPullChangeHandler,
    Future<void> Function(bool Function() isCurrent)? postPullRunHandler,
    AdoptedDefaultsMerger? adoptedDefaultsMerger,
    DateTime Function()? clock,
  }) : _authRepository = authRepository,
       _metadataRepository = metadataRepository,
       _connectivityChecker = connectivityChecker,
       _batcher = batcher,
       _pushClient = pushClient,
       _pullClient = pullClient,
       _outboxDao = outboxDao,
       _localApplier = localApplier,
       _remoteApplier = remoteApplier,
       _database = database,
       _conflictResolver = conflictResolver,
       _accountGenerationGuard = accountGenerationGuard,
       _postPullChangeHandler = postPullChangeHandler,
       _postPullRunHandler = postPullRunHandler,
       _adoptedDefaultsMerger =
           adoptedDefaultsMerger ?? AdoptedDefaultsMerger(database),
       _clock = clock ?? _utcNow;

  final AuthRepository _authRepository;
  final SyncMetadataRepository _metadataRepository;
  final SyncConnectivityChecker _connectivityChecker;
  final SyncBatcher _batcher;
  final SyncPushClient _pushClient;
  final SyncPullClient _pullClient;
  final SyncOutboxDao _outboxDao;
  final Phase6SyncLocalApplier _localApplier;
  final Phase7SyncRemoteApplier _remoteApplier;
  final AppDatabase _database;
  final SyncConflictResolver _conflictResolver;
  final SyncAccountGenerationGuard _accountGenerationGuard;
  final Future<void> Function(
    List<SyncPullChange> changes,
    bool Function() isCurrent,
  )?
  _postPullChangeHandler;

  /// Runs once after a pull run that finished without errors.
  final Future<void> Function(bool Function() isCurrent)? _postPullRunHandler;
  final AdoptedDefaultsMerger _adoptedDefaultsMerger;
  final DateTime Function() _clock;
  bool _pausedForSignOut = false;
  Future<void> _serialTail = Future.value();
  Future<SyncPushRunResult>? _pushInFlight;
  Future<SyncPullRunResult>? _pullInFlight;

  Future<void> pauseForSignOut() async {
    _pausedForSignOut = true;
    await _serialTail;
  }

  void resumeAfterSignOutAttempt() {
    _pausedForSignOut = false;
  }

  Future<T> _enqueue<T>(Future<T> Function() run) {
    final queued = _serialTail.then((_) => run());
    _serialTail = queued.then<void>(
      (_) {},
      onError: (Object _, StackTrace stackTrace) {},
    );
    return queued;
  }

  static const omittedOperationResultMessage =
      'Backend response omitted the operation result.';

  Future<SyncPushRunResult> runPushOnce() {
    if (_pausedForSignOut) {
      return Future.value(const SyncPushRunResult.pausedForSignOut());
    }
    final inFlight = _pushInFlight;
    if (inFlight != null) return inFlight;
    final future = _enqueue(() {
      if (_pausedForSignOut) {
        return Future.value(const SyncPushRunResult.pausedForSignOut());
      }
      return _runPushOnce();
    });
    _pushInFlight = future;
    future.then(
      (_) {
        if (identical(_pushInFlight, future)) _pushInFlight = null;
      },
      onError: (Object _, StackTrace stackTrace) {
        if (identical(_pushInFlight, future)) _pushInFlight = null;
      },
    );
    return future;
  }

  Future<SyncPushRunResult> _runPushOnce() async {
    final stopwatch = Stopwatch()..start();
    final user =
        _authRepository.currentUser ?? await _authRepository.refreshSession();
    if (user == null) {
      return const SyncPushRunResult.skippedNoAuth();
    }
    final account = _accountGenerationGuard.capture(user.id);
    if (!_isCurrent(account)) {
      return const SyncPushRunResult.skippedStaleAccount();
    }

    final deviceId = await _metadataRepository.getDeviceId();
    if (!_isCurrent(account)) {
      return const SyncPushRunResult.skippedStaleAccount();
    }
    if (deviceId == null || deviceId.trim().isEmpty) {
      return const SyncPushRunResult.skippedNoDeviceId();
    }

    if (!await _connectivityChecker.isOnline()) {
      return const SyncPushRunResult.skippedOffline();
    }
    if (!_isCurrent(account)) {
      return const SyncPushRunResult.skippedStaleAccount();
    }

    if (await _isPullBeforePushPending()) {
      if (!_isCurrent(account)) {
        return const SyncPushRunResult.skippedStaleAccount();
      }
      return const SyncPushRunResult.heldForFirstPull();
    }

    final staleThreshold = _clock().subtract(SyncLimits.staleSyncingAfter);
    try {
      await _database.transaction(() async {
        _ensureCurrent(account);
        final recoveredCount = await _outboxDao.resetStaleSyncingOperations(
          threshold: staleThreshold,
        );
        _ensureCurrent(account);
        await _metadataRepository.setMetadataValue(
          SyncMetadataKeys.lastStaleSyncingRecoveredCount,
          '$recoveredCount',
        );
        _ensureCurrent(account);
      });
    } on _StaleSyncAccountException {
      return const SyncPushRunResult.skippedStaleAccount();
    }

    int totalSelected = 0;
    int totalAccepted = 0;
    int totalConflict = 0;
    int totalRejected = 0;
    int batchesPushed = 0;
    SyncPushRunStatus finalStatus = SyncPushRunStatus.noOp;
    String? lastErrorMessage;

    int loopCount = 0;
    final int maxLoops = SyncLimits.maxPushBatchesPerRun;
    bool hasMore = false;

    while (loopCount < maxLoops) {
      loopCount++;
      final request = await _batcher.buildNextPushRequest(deviceId: deviceId);
      if (!_isCurrent(account)) {
        return const SyncPushRunResult.skippedStaleAccount();
      }
      if (request.operations.isEmpty) {
        if (totalSelected == 0) {
          finalStatus = SyncPushRunStatus.noOp;
        } else {
          finalStatus = SyncPushRunStatus.pushed;
        }
        hasMore = false;
        break;
      }

      try {
        await _markOperationsSyncing(request.operations, account);
      } on _StaleSyncAccountException {
        return const SyncPushRunResult.skippedStaleAccount();
      }

      SyncPushResponse response;
      try {
        response = await _pushClient.push(request);
      } on SyncPushAuthException {
        if (!_isCurrent(account)) {
          return const SyncPushRunResult.skippedStaleAccount();
        }
        try {
          await _restoreOperationsToPending(request.operations, account);
        } on _StaleSyncAccountException {
          return const SyncPushRunResult.skippedStaleAccount();
        }
        finalStatus = SyncPushRunStatus.skippedNoAuth;
        break;
      } on SyncPushException catch (error) {
        if (!_isCurrent(account)) {
          return const SyncPushRunResult.skippedStaleAccount();
        }
        try {
          await _markOperationsFailed(
            request.operations,
            error.message,
            account,
          );
        } on _StaleSyncAccountException {
          return const SyncPushRunResult.skippedStaleAccount();
        }
        finalStatus = SyncPushRunStatus.failed;
        lastErrorMessage = error.message;
        totalSelected += request.operations.length;
        break;
      } on Object catch (error) {
        if (!_isCurrent(account)) {
          return const SyncPushRunResult.skippedStaleAccount();
        }
        final message = 'Unexpected push sync failure: $error';
        try {
          await _markOperationsFailed(request.operations, message, account);
        } on _StaleSyncAccountException {
          return const SyncPushRunResult.skippedStaleAccount();
        }
        finalStatus = SyncPushRunStatus.failed;
        lastErrorMessage = message;
        totalSelected += request.operations.length;
        break;
      }

      if (!_isCurrent(account)) {
        return const SyncPushRunResult.skippedStaleAccount();
      }
      try {
        await _applyPushResponse(request.operations, response, account);
      } on _StaleSyncAccountException {
        return const SyncPushRunResult.skippedStaleAccount();
      }

      batchesPushed++;
      totalSelected += request.operations.length;
      totalAccepted += response.accepted.length;
      totalConflict += response.conflicts.length;
      totalRejected += response.rejected.length;

      if (request.operations.length < _batcher.batchSize) {
        finalStatus = SyncPushRunStatus.pushed;
        hasMore = false;
        break;
      }
    }

    if (loopCount >= maxLoops && finalStatus == SyncPushRunStatus.noOp) {
      if (totalSelected > 0) {
        finalStatus = SyncPushRunStatus.pushed;
        if (!_isCurrent(account)) {
          return const SyncPushRunResult.skippedStaleAccount();
        }
        final remainingPending = await _outboxDao.countPendingOperations();
        hasMore = remainingPending > 0;
      }
    }

    stopwatch.stop();
    final durationMs = stopwatch.elapsedMilliseconds;
    try {
      await _database.transaction(() async {
        _ensureCurrent(account);
        await _metadataRepository.setMetadataValue(
          SyncMetadataKeys.lastSyncDurationMs,
          '$durationMs',
        );
        _ensureCurrent(account);
        await _metadataRepository.setMetadataValue(
          SyncMetadataKeys.lastPushBatchCount,
          '$batchesPushed',
        );
        _ensureCurrent(account);
        await _metadataRepository.setMetadataValue(
          SyncMetadataKeys.lastPushedOperationsCount,
          '$totalAccepted',
        );
        _ensureCurrent(account);
      });
    } on _StaleSyncAccountException {
      return const SyncPushRunResult.skippedStaleAccount();
    }

    return SyncPushRunResult(
      status: finalStatus,
      selectedCount: totalSelected,
      acceptedCount: totalAccepted,
      conflictCount: totalConflict,
      rejectedCount: totalRejected,
      errorMessage: lastErrorMessage,
      hasMore: hasMore,
    );
  }

  Future<SyncPullRunResult> runPullOnce() {
    if (_pausedForSignOut) {
      return Future.value(const SyncPullRunResult.pausedForSignOut());
    }
    final inFlight = _pullInFlight;
    if (inFlight != null) return inFlight;
    final future = _enqueue(() {
      if (_pausedForSignOut) {
        return Future.value(const SyncPullRunResult.pausedForSignOut());
      }
      return _runPullOnce();
    });
    _pullInFlight = future;
    future.then(
      (_) {
        if (identical(_pullInFlight, future)) _pullInFlight = null;
      },
      onError: (Object _, StackTrace stackTrace) {
        if (identical(_pullInFlight, future)) _pullInFlight = null;
      },
    );
    return future;
  }

  Future<SyncPullRunResult> _runPullOnce() async {
    final stopwatch = Stopwatch()..start();
    final user =
        _authRepository.currentUser ?? await _authRepository.refreshSession();
    if (user == null) {
      return const SyncPullRunResult.skippedNoAuth();
    }
    final account = _accountGenerationGuard.capture(user.id);
    if (!_isCurrent(account)) {
      return const SyncPullRunResult.skippedStaleAccount();
    }

    final deviceId = await _metadataRepository.getDeviceId();
    if (!_isCurrent(account)) {
      return const SyncPullRunResult.skippedStaleAccount();
    }
    if (deviceId == null || deviceId.trim().isEmpty) {
      return const SyncPullRunResult.skippedNoDeviceId();
    }

    if (!await _connectivityChecker.isOnline()) {
      return const SyncPullRunResult.skippedOffline();
    }
    if (!_isCurrent(account)) {
      return const SyncPullRunResult.skippedStaleAccount();
    }

    int totalChanges = 0;
    String? lastServerCursor;
    SyncPullRunStatus finalStatus = SyncPullRunStatus.noOp;
    String? lastErrorMessage;
    int pagesPulled = 0;
    bool hasMore = false;

    int loopCount = 0;
    final int maxLoops = SyncLimits.maxPullPagesPerRun;

    while (loopCount < maxLoops) {
      loopCount++;
      final cursor = await _metadataRepository.getLastPullCursor();
      if (!_isCurrent(account)) {
        return const SyncPullRunResult.skippedStaleAccount();
      }
      final request = SyncPullRequest(
        deviceId: deviceId,
        sinceCursor: cursor,
        limit: SyncLimits.pullPageSize,
      );

      SyncPullResponse response;
      try {
        response = await _pullClient.pull(request);
      } on SyncPullAuthException {
        if (!_isCurrent(account)) {
          return const SyncPullRunResult.skippedStaleAccount();
        }
        finalStatus = SyncPullRunStatus.skippedNoAuth;
        break;
      } on SyncPullException catch (error) {
        if (!_isCurrent(account)) {
          return const SyncPullRunResult.skippedStaleAccount();
        }
        finalStatus = SyncPullRunStatus.failed;
        lastErrorMessage = error.message;
        break;
      } on Object catch (error) {
        if (!_isCurrent(account)) {
          return const SyncPullRunResult.skippedStaleAccount();
        }
        finalStatus = SyncPullRunStatus.failed;
        lastErrorMessage = 'Unexpected pull sync failure: $error';
        break;
      }

      if (!_isCurrent(account)) {
        return const SyncPullRunResult.skippedStaleAccount();
      }

      final appliedAt = _clock();
      try {
        await _database.transaction(() async {
          _ensureCurrent(account);
          await _remoteApplier.applyChanges(
            response.changes,
            lastSyncedAt: appliedAt,
          );
          _ensureCurrent(account);
          await _metadataRepository.setLastPullCursor(response.serverCursor);
          _ensureCurrent(account);
        });
      } on _StaleSyncAccountException {
        return const SyncPullRunResult.skippedStaleAccount();
      } on Object catch (error) {
        finalStatus = SyncPullRunStatus.failed;
        totalChanges += response.changes.length;
        lastServerCursor = response.serverCursor;
        lastErrorMessage = 'Failed to apply pull changes locally: $error';
        break;
      }

      pagesPulled++;

      if (response.changes.isEmpty) {
        if (totalChanges == 0) {
          finalStatus = SyncPullRunStatus.noOp;
        } else {
          finalStatus = SyncPullRunStatus.pulled;
        }
        lastServerCursor = response.serverCursor;
        hasMore = false;
        break;
      }

      if (_postPullChangeHandler != null) {
        try {
          _ensureCurrent(account);
          await _postPullChangeHandler(
            response.changes,
            () => _isCurrent(account),
          );
          _ensureCurrent(account);
        } on _StaleSyncAccountException {
          return const SyncPullRunResult.skippedStaleAccount();
        } on Object catch (error) {
          finalStatus = SyncPullRunStatus.failed;
          totalChanges += response.changes.length;
          lastServerCursor = response.serverCursor;
          lastErrorMessage = 'Failed to run post-pull side effects: $error';
          break;
        }
      }

      totalChanges += response.changes.length;
      lastServerCursor = response.serverCursor;

      if (!response.hasMore) {
        finalStatus = SyncPullRunStatus.pulled;
        hasMore = false;
        break;
      }
    }

    if (loopCount >= maxLoops && finalStatus == SyncPullRunStatus.noOp) {
      if (totalChanges > 0) {
        finalStatus = SyncPullRunStatus.pulled;
        hasMore = true;
      }
    }

    final pullFinished =
        !hasMore &&
        (finalStatus == SyncPullRunStatus.pulled ||
            finalStatus == SyncPullRunStatus.noOp);
    if (pullFinished) {
      try {
        if (await _mergeAdoptedDefaultsAfterFirstPull(account)) {
          // The held push can go now.
          hasMore = true;
        }
        final runHandler = _postPullRunHandler;
        if (runHandler != null) {
          _ensureCurrent(account);
          await runHandler(() => _isCurrent(account));
          _ensureCurrent(account);
        }
      } on _StaleSyncAccountException {
        return const SyncPullRunResult.skippedStaleAccount();
      } on Object catch (error) {
        finalStatus = SyncPullRunStatus.failed;
        lastErrorMessage = 'Failed to finish the pull: $error';
      }
    }

    stopwatch.stop();
    final durationMs = stopwatch.elapsedMilliseconds;
    try {
      await _database.transaction(() async {
        _ensureCurrent(account);
        await _metadataRepository.setMetadataValue(
          SyncMetadataKeys.lastSyncDurationMs,
          '$durationMs',
        );
        _ensureCurrent(account);
        await _metadataRepository.setMetadataValue(
          SyncMetadataKeys.lastPullPageCount,
          '$pagesPulled',
        );
        _ensureCurrent(account);
      });
    } on _StaleSyncAccountException {
      return const SyncPullRunResult.skippedStaleAccount();
    }

    return SyncPullRunResult(
      status: finalStatus,
      changeCount: totalChanges,
      serverCursor: lastServerCursor,
      errorMessage: lastErrorMessage,
      hasMore: hasMore,
    );
  }

  Future<bool> _isPullBeforePushPending() async {
    final value = await _metadataRepository.getMetadataValue(
      SyncMetadataKeys.pullBeforePushPending,
    );
    return value != null && value.isNotEmpty;
  }

  /// After the first full pull that follows a guest adoption, merges the
  /// guest's default rows into the account's copies and lets pushing start.
  /// Returns true when the hold was lifted.
  Future<bool> _mergeAdoptedDefaultsAfterFirstPull(
    SyncAccountSnapshot account,
  ) async {
    if (!await _isPullBeforePushPending()) return false;
    _ensureCurrent(account);
    await _database.transaction(() async {
      _ensureCurrent(account);
      final merged = await _adoptedDefaultsMerger.merge(
        userId: account.userId,
        now: _clock(),
      );
      _ensureCurrent(account);
      if (merged.changedReminders) {
        // Retired guest reminders still have alarms; the rebuild cancels
        // them and schedules the account's own reminders.
        await _metadataRepository.setMetadataValue(
          SyncMetadataKeys.postPullReminderRebuildPending,
          '1',
        );
      }
      await _metadataRepository.setMetadataValue(
        SyncMetadataKeys.pullBeforePushPending,
        null,
      );
      _ensureCurrent(account);
    });
    return true;
  }

  Future<void> _markOperationsSyncing(
    List<PendingSyncOperation> operations,
    SyncAccountSnapshot account,
  ) async {
    final attemptedAt = _clock();
    await _database.transaction(() async {
      _ensureCurrent(account);
      for (final operation in operations) {
        await _outboxDao.updateOperationStatus(
          operationId: operation.operationId,
          status: SyncOutboxStatuses.syncing,
          errorMessage: null,
          lastAttemptAt: attemptedAt,
        );
        _ensureCurrent(account);
      }
    });
  }

  Future<void> _restoreOperationsToPending(
    List<PendingSyncOperation> operations,
    SyncAccountSnapshot account,
  ) async {
    await _database.transaction(() async {
      _ensureCurrent(account);
      for (final operation in operations) {
        await _outboxDao.updateOperationStatus(
          operationId: operation.operationId,
          status: SyncOutboxStatuses.pending,
          errorMessage: null,
        );
        _ensureCurrent(account);
      }
    });
  }

  Future<void> _markOperationsFailed(
    List<PendingSyncOperation> operations,
    String message,
    SyncAccountSnapshot account,
  ) async {
    final attemptedAt = _clock();
    await _database.transaction(() async {
      _ensureCurrent(account);
      for (final operation in operations) {
        await _outboxDao.updateOperationStatus(
          operationId: operation.operationId,
          status: SyncOutboxStatuses.failed,
          errorMessage: message,
          lastAttemptAt: attemptedAt,
          incrementAttempt: true,
        );
        _ensureCurrent(account);
      }
    });
  }

  Future<void> _applyPushResponse(
    List<PendingSyncOperation> operations,
    SyncPushResponse response,
    SyncAccountSnapshot account,
  ) async {
    final operationsById = {
      for (final operation in operations) operation.operationId: operation,
    };
    final attemptedAt = _clock();
    final returnedOperationIds = <String>{
      for (final accepted in response.accepted) accepted.operationId,
      for (final rejected in response.rejected) rejected.operationId,
      for (final conflict in response.conflicts) conflict.operationId,
    };

    await _database.transaction(() async {
      _ensureCurrent(account);
      for (final accepted in response.accepted) {
        final operation = operationsById[accepted.operationId];
        if (operation == null) continue;
        await _outboxDao.updateOperationStatus(
          operationId: operation.operationId,
          status: SyncOutboxStatuses.synced,
          errorMessage: null,
          lastAttemptAt: attemptedAt,
          incrementAttempt: true,
        );

        final targetTable = accepted.tableName ?? operation.tableName;
        final targetRemoteId =
            accepted.recordRemoteId ?? operation.recordRemoteId;

        final hasNewerPending = await _outboxDao.hasPendingOperationsForRecord(
          tableName: targetTable,
          recordRemoteId: operation.recordRemoteId,
          alternateRemoteId: targetRemoteId,
          excludeOperationId: operation.operationId,
        );

        if (hasNewerPending && accepted.serverVersion != null) {
          await _outboxDao.rebasePendingOperationsAfterAccepted(
            tableName: targetTable,
            recordRemoteId: operation.recordRemoteId,
            alternateRemoteId: targetRemoteId,
            acceptedBaseVersion: operation.baseVersion,
            serverVersion: accepted.serverVersion!,
            excludeOperationId: operation.operationId,
          );
        }

        await _localApplier.markSynced(
          tableName: targetTable,
          originalRemoteId: operation.recordRemoteId,
          recordRemoteId: targetRemoteId,
          lastSyncedAt: attemptedAt,
          serverVersion: accepted.serverVersion,
          serverUpdatedAt: accepted.serverUpdatedAt,
          preservePending: hasNewerPending,
        );
        _ensureCurrent(account);
      }

      for (final rejected in response.rejected) {
        final operation = operationsById[rejected.operationId];
        if (operation == null) continue;
        await _outboxDao.updateOperationStatus(
          operationId: operation.operationId,
          status: SyncOutboxStatuses.failed,
          errorMessage: _rejectionMessage(rejected),
          lastAttemptAt: attemptedAt,
          incrementAttempt: true,
        );
        _ensureCurrent(account);
      }

      for (final conflict in response.conflicts) {
        final operation = operationsById[conflict.operationId];
        if (operation == null) continue;
        // Sanitize local/server payloads to redact sensitive details
        final sanitizedLocal = _redactSensitiveFields(
          conflict.tableName,
          conflict.localPayload,
        );
        final sanitizedServer = _redactSensitiveFields(
          conflict.tableName,
          conflict.serverPayload,
        );

        final sanitizedConflict = SyncPushConflict(
          operationId: conflict.operationId,
          tableName: conflict.tableName,
          recordRemoteId: conflict.recordRemoteId,
          operationType: conflict.operationType,
          baseVersion: conflict.baseVersion,
          serverVersion: conflict.serverVersion,
          serverUpdatedAt: conflict.serverUpdatedAt,
          localPayload: sanitizedLocal,
          serverPayload: sanitizedServer,
          resolutionHint: conflict.resolutionHint,
        );

        await _outboxDao.updateOperationStatus(
          operationId: operation.operationId,
          status: SyncOutboxStatuses.conflict,
          errorMessage: jsonEncode(sanitizedConflict.toJson()),
          lastAttemptAt: attemptedAt,
          incrementAttempt: true,
        );
        await _localApplier.markConflict(
          tableName: conflict.tableName,
          originalRemoteId: operation.recordRemoteId,
          recordRemoteId: conflict.recordRemoteId,
        );

        // Log the push conflict details locally into SQLite
        final companion = SyncConflictsCompanion.insert(
          operationId: conflict.operationId,
          recordTableName: conflict.tableName,
          recordRemoteId: conflict.recordRemoteId,
          operationType: conflict.operationType.wireName,
          baseVersion: Value(conflict.baseVersion),
          serverVersion: conflict.serverVersion,
          localPayloadJson: jsonEncode(sanitizedLocal),
          serverPayloadJson: jsonEncode(sanitizedServer),
          resolutionStatus: const Value('pending'),
        );
        await _database
            .into(_database.syncConflicts)
            .insert(
              companion,
              onConflict: DoUpdate(
                (old) => companion,
                target: [_database.syncConflicts.operationId],
              ),
            );

        // Auto-resolve conflict locally
        await _conflictResolver.resolveConflict(conflict);
        _ensureCurrent(account);
      }

      for (final operation in operations) {
        if (returnedOperationIds.contains(operation.operationId)) {
          continue;
        }

        await _outboxDao.updateOperationStatus(
          operationId: operation.operationId,
          status: SyncOutboxStatuses.failed,
          errorMessage: omittedOperationResultMessage,
          lastAttemptAt: attemptedAt,
          incrementAttempt: true,
        );
        _ensureCurrent(account);
      }
    });
  }

  bool _isCurrent(SyncAccountSnapshot account) {
    return _accountGenerationGuard.isCurrent(account) &&
        _authRepository.currentUser?.id == account.userId;
  }

  void _ensureCurrent(SyncAccountSnapshot account) {
    if (!_isCurrent(account)) throw const _StaleSyncAccountException();
  }

  String _rejectionMessage(SyncPushRejected rejected) {
    return '${SyncRetryPolicy.serverRejectedPrefix}'
        '${rejected.reasonCode}: ${rejected.message}';
  }

  Map<String, dynamic> _redactSensitiveFields(
    String tableName,
    Map<String, dynamic> payload,
  ) {
    return LogSanitizer.sanitizeMap(payload, tableName: tableName);
  }
}

final class _StaleSyncAccountException implements Exception {
  const _StaleSyncAccountException();
}

DateTime _utcNow() => DateTime.now().toUtc();
