import 'dart:convert';
import 'package:drift/drift.dart' show Value, DoUpdate;

import '../../../src/core/database/app_database.dart';
import '../../../src/core/database/database_enums.dart';
import '../../../src/core/sync/sync_outbox_dao.dart';
import '../../auth/domain/auth_repository.dart';
import '../data/phase6_sync_local_applier.dart';
import '../data/phase7_sync_remote_applier.dart';
import '../data/sync_metadata_repository.dart';
import '../domain/sync_pull_client.dart';
import '../domain/sync_pull_models.dart';
import '../domain/sync_push_client.dart';
import '../domain/sync_push_models.dart';
import '../data/sync_conflict_resolver.dart';
import 'sync_batcher.dart';
import 'sync_connectivity_checker.dart';
import '../../utils/log_sanitizer.dart';

enum SyncPushRunStatus {
  skippedNoAuth,
  skippedNoDeviceId,
  skippedOffline,
  noOp,
  pushed,
  failed,
}

enum SyncPullRunStatus {
  skippedNoAuth,
  skippedNoDeviceId,
  skippedOffline,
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
  });

  const SyncPullRunResult.skippedNoAuth()
    : this(status: SyncPullRunStatus.skippedNoAuth, changeCount: 0);

  const SyncPullRunResult.skippedNoDeviceId()
    : this(status: SyncPullRunStatus.skippedNoDeviceId, changeCount: 0);

  const SyncPullRunResult.skippedOffline()
    : this(status: SyncPullRunStatus.skippedOffline, changeCount: 0);

  const SyncPullRunResult.noOp({required String serverCursor})
    : this(
        status: SyncPullRunStatus.noOp,
        changeCount: 0,
        serverCursor: serverCursor,
      );

  final SyncPullRunStatus status;
  final int changeCount;
  final String? serverCursor;
  final String? errorMessage;
}

final class SyncPushRunResult {
  const SyncPushRunResult({
    required this.status,
    required this.selectedCount,
    required this.acceptedCount,
    required this.conflictCount,
    required this.rejectedCount,
    this.errorMessage,
  });

  const SyncPushRunResult.skippedNoAuth()
    : this(
        status: SyncPushRunStatus.skippedNoAuth,
        selectedCount: 0,
        acceptedCount: 0,
        conflictCount: 0,
        rejectedCount: 0,
      );

  const SyncPushRunResult.skippedNoDeviceId()
    : this(
        status: SyncPushRunStatus.skippedNoDeviceId,
        selectedCount: 0,
        acceptedCount: 0,
        conflictCount: 0,
        rejectedCount: 0,
      );

  const SyncPushRunResult.skippedOffline()
    : this(
        status: SyncPushRunStatus.skippedOffline,
        selectedCount: 0,
        acceptedCount: 0,
        conflictCount: 0,
        rejectedCount: 0,
      );

  const SyncPushRunResult.noOp()
    : this(
        status: SyncPushRunStatus.noOp,
        selectedCount: 0,
        acceptedCount: 0,
        conflictCount: 0,
        rejectedCount: 0,
      );

  final SyncPushRunStatus status;
  final int selectedCount;
  final int acceptedCount;
  final int conflictCount;
  final int rejectedCount;
  final String? errorMessage;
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
    Future<void> Function(List<SyncPullChange> changes)? postPullChangeHandler,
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
       _postPullChangeHandler = postPullChangeHandler,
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
  final Future<void> Function(List<SyncPullChange> changes)?
  _postPullChangeHandler;
  final DateTime Function() _clock;

  static const omittedOperationResultMessage =
      'Backend response omitted the operation result.';

  Future<SyncPushRunResult> runPushOnce() async {
    final user =
        _authRepository.currentUser ?? await _authRepository.refreshSession();
    if (user == null) {
      return const SyncPushRunResult.skippedNoAuth();
    }

    final deviceId = await _metadataRepository.getDeviceId();
    if (deviceId == null || deviceId.trim().isEmpty) {
      return const SyncPushRunResult.skippedNoDeviceId();
    }

    if (!await _connectivityChecker.isOnline()) {
      return const SyncPushRunResult.skippedOffline();
    }

    final request = await _batcher.buildNextPushRequest(deviceId: deviceId);
    if (request.operations.isEmpty) {
      return const SyncPushRunResult.noOp();
    }

    await _markOperationsSyncing(request.operations);

    SyncPushResponse response;
    try {
      response = await _pushClient.push(request);
    } on SyncPushAuthException {
      await _restoreOperationsToPending(request.operations);
      return const SyncPushRunResult.skippedNoAuth();
    } on SyncPushException catch (error) {
      await _markOperationsFailed(request.operations, error.message);
      return SyncPushRunResult(
        status: SyncPushRunStatus.failed,
        selectedCount: request.operations.length,
        acceptedCount: 0,
        conflictCount: 0,
        rejectedCount: 0,
        errorMessage: error.message,
      );
    } on Object catch (error) {
      final message = 'Unexpected push sync failure: $error';
      await _markOperationsFailed(request.operations, message);
      return SyncPushRunResult(
        status: SyncPushRunStatus.failed,
        selectedCount: request.operations.length,
        acceptedCount: 0,
        conflictCount: 0,
        rejectedCount: 0,
        errorMessage: message,
      );
    }

    await _applyPushResponse(request.operations, response);

    return SyncPushRunResult(
      status: SyncPushRunStatus.pushed,
      selectedCount: request.operations.length,
      acceptedCount: response.accepted.length,
      conflictCount: response.conflicts.length,
      rejectedCount: response.rejected.length,
    );
  }

  Future<SyncPullRunResult> runPullOnce() async {
    final user =
        _authRepository.currentUser ?? await _authRepository.refreshSession();
    if (user == null) {
      return const SyncPullRunResult.skippedNoAuth();
    }

    final deviceId = await _metadataRepository.getDeviceId();
    if (deviceId == null || deviceId.trim().isEmpty) {
      return const SyncPullRunResult.skippedNoDeviceId();
    }

    if (!await _connectivityChecker.isOnline()) {
      return const SyncPullRunResult.skippedOffline();
    }

    final request = SyncPullRequest(
      deviceId: deviceId,
      sinceCursor: await _metadataRepository.getLastPullCursor(),
    );

    SyncPullResponse response;
    try {
      response = await _pullClient.pull(request);
    } on SyncPullAuthException {
      return const SyncPullRunResult.skippedNoAuth();
    } on SyncPullException catch (error) {
      return SyncPullRunResult(
        status: SyncPullRunStatus.failed,
        changeCount: 0,
        errorMessage: error.message,
      );
    } on Object catch (error) {
      return SyncPullRunResult(
        status: SyncPullRunStatus.failed,
        changeCount: 0,
        errorMessage: 'Unexpected pull sync failure: $error',
      );
    }

    final appliedAt = _clock();
    try {
      await _database.transaction(() async {
        await _remoteApplier.applyChanges(
          response.changes,
          lastSyncedAt: appliedAt,
        );
        await _metadataRepository.setLastPullCursor(response.serverCursor);
      });
    } on Object catch (error) {
      return SyncPullRunResult(
        status: SyncPullRunStatus.failed,
        changeCount: response.changes.length,
        serverCursor: response.serverCursor,
        errorMessage: 'Failed to apply pull changes locally: $error',
      );
    }

    if (response.changes.isEmpty) {
      return SyncPullRunResult.noOp(serverCursor: response.serverCursor);
    }

    if (_postPullChangeHandler != null) {
      try {
        await _postPullChangeHandler(response.changes);
      } on Object catch (error) {
        return SyncPullRunResult(
          status: SyncPullRunStatus.failed,
          changeCount: response.changes.length,
          serverCursor: response.serverCursor,
          errorMessage: 'Failed to run post-pull side effects: $error',
        );
      }
    }

    return SyncPullRunResult(
      status: SyncPullRunStatus.pulled,
      changeCount: response.changes.length,
      serverCursor: response.serverCursor,
    );
  }

  Future<void> _markOperationsSyncing(
    List<PendingSyncOperation> operations,
  ) async {
    await _database.transaction(() async {
      for (final operation in operations) {
        await _outboxDao.updateOperationStatus(
          operationId: operation.operationId,
          status: SyncOutboxStatuses.syncing,
          errorMessage: null,
        );
      }
    });
  }

  Future<void> _restoreOperationsToPending(
    List<PendingSyncOperation> operations,
  ) async {
    await _database.transaction(() async {
      for (final operation in operations) {
        await _outboxDao.updateOperationStatus(
          operationId: operation.operationId,
          status: SyncOutboxStatuses.pending,
          errorMessage: null,
        );
      }
    });
  }

  Future<void> _markOperationsFailed(
    List<PendingSyncOperation> operations,
    String message,
  ) async {
    final attemptedAt = _clock();
    await _database.transaction(() async {
      for (final operation in operations) {
        await _outboxDao.updateOperationStatus(
          operationId: operation.operationId,
          status: SyncOutboxStatuses.failed,
          errorMessage: message,
          lastAttemptAt: attemptedAt,
          incrementAttempt: true,
        );
      }
    });
  }

  Future<void> _applyPushResponse(
    List<PendingSyncOperation> operations,
    SyncPushResponse response,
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
        await _localApplier.markSynced(
          tableName: accepted.tableName ?? operation.tableName,
          recordRemoteId: accepted.recordRemoteId ?? operation.recordRemoteId,
          lastSyncedAt: attemptedAt,
          serverVersion: accepted.serverVersion,
        );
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
      }
    });
  }

  String _rejectionMessage(SyncPushRejected rejected) {
    return '${rejected.reasonCode}: ${rejected.message}';
  }

  Map<String, dynamic> _redactSensitiveFields(
    String tableName,
    Map<String, dynamic> payload,
  ) {
    return LogSanitizer.sanitizeMap(payload, tableName: tableName);
  }
}

DateTime _utcNow() => DateTime.now().toUtc();
