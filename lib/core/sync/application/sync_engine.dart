import 'dart:convert';

import '../../../src/core/database/app_database.dart';
import '../../../src/core/database/database_enums.dart';
import '../../../src/core/sync/sync_outbox_dao.dart';
import '../../auth/domain/auth_repository.dart';
import '../data/phase6_sync_local_applier.dart';
import '../data/sync_metadata_repository.dart';
import '../domain/sync_push_client.dart';
import '../domain/sync_push_models.dart';
import 'sync_batcher.dart';
import 'sync_connectivity_checker.dart';

enum SyncPushRunStatus {
  skippedNoAuth,
  skippedNoDeviceId,
  skippedOffline,
  noOp,
  pushed,
  failed,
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
    required SyncOutboxDao outboxDao,
    required Phase6SyncLocalApplier localApplier,
    required AppDatabase database,
    DateTime Function()? clock,
  }) : _authRepository = authRepository,
       _metadataRepository = metadataRepository,
       _connectivityChecker = connectivityChecker,
       _batcher = batcher,
       _pushClient = pushClient,
       _outboxDao = outboxDao,
       _localApplier = localApplier,
       _database = database,
       _clock = clock ?? _utcNow;

  final AuthRepository _authRepository;
  final SyncMetadataRepository _metadataRepository;
  final SyncConnectivityChecker _connectivityChecker;
  final SyncBatcher _batcher;
  final SyncPushClient _pushClient;
  final SyncOutboxDao _outboxDao;
  final Phase6SyncLocalApplier _localApplier;
  final AppDatabase _database;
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
        await _outboxDao.updateOperationStatus(
          operationId: operation.operationId,
          status: SyncOutboxStatuses.conflict,
          errorMessage: jsonEncode(conflict.toJson()),
          lastAttemptAt: attemptedAt,
          incrementAttempt: true,
        );
        await _localApplier.markConflict(
          tableName: conflict.tableName,
          recordRemoteId: conflict.recordRemoteId,
        );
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
}

DateTime _utcNow() => DateTime.now().toUtc();
