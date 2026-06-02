import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/supabase_auth_repository.dart';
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
import 'sync_connectivity_checker.dart';
import 'sync_engine.dart';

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
  return SyncBatcher(ref.watch(syncOutboxDaoProvider), includeFailed: true);
});

final syncEngineProvider = Provider<SyncEngine>((ref) {
  final database = ref.watch(appDatabaseProvider);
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
    this.lastPullCursor,
    this.lastResult,
    this.lastPullResult,
  });

  final Phase6OutboxCounts counts;
  final Phase6SyncDiagnostics diagnostics;
  final DateTime? lastPushAttemptAt;
  final DateTime? lastPullAttemptAt;
  final DateTime? lastPushSuccessAt;
  final DateTime? lastPullSuccessAt;
  final DateTime? lastSyncSuccessAt;
  final String? lastPullCursor;
  final Phase6ManualPushResult? lastResult;
  final Phase7ManualPullResult? lastPullResult;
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
      SyncPushRunStatus.noOp => 'No Phase 6 operations to push',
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
    return _loadState();
  }

  Future<void> forcePush() async {
    state = const AsyncLoading<Phase6ManualPushState>();

    final metadataDao = ref.read(syncMetadataDaoProvider);
    final now = DateTime.now().toUtc();
    await metadataDao.setValue(
      SyncMetadataKeys.lastPushAt,
      now.toIso8601String(),
    );

    final result = await ref.read(syncRunPushOnceProvider)();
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

    final refreshed = await _loadState(
      lastResult: Phase6ManualPushResult.fromRunResult(result),
    );
    state = AsyncData(refreshed);
  }

  Future<void> forcePull() async {
    state = const AsyncLoading<Phase6ManualPushState>();

    final metadataDao = ref.read(syncMetadataDaoProvider);
    final now = DateTime.now().toUtc();
    await metadataDao.setValue(
      SyncMetadataKeys.lastPullAt,
      now.toIso8601String(),
    );

    final result = await ref.read(syncRunPullOnceProvider)();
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

    final refreshed = await _loadState(
      lastPullResult: Phase7ManualPullResult.fromRunResult(result),
    );
    state = AsyncData(refreshed);
  }

  Future<void> forceSync() async {
    state = const AsyncLoading<Phase6ManualPushState>();

    final metadataDao = ref.read(syncMetadataDaoProvider);
    final now = DateTime.now().toUtc();
    await metadataDao.setValue(
      SyncMetadataKeys.lastPushAt,
      now.toIso8601String(),
    );

    final pushResult = await ref.read(syncRunPushOnceProvider)();
    final afterPush = DateTime.now().toUtc();
    await metadataDao.setValue(
      SyncMetadataKeys.lastPullAt,
      afterPush.toIso8601String(),
    );
    final pullResult = await ref.read(syncRunPullOnceProvider)();
    final successAt = DateTime.now().toUtc();

    if (_isSuccessful(pushResult.status)) {
      await metadataDao.setValue(
        SyncMetadataKeys.lastPushSuccessAt,
        successAt.toIso8601String(),
      );
    }
    if (_isPullSuccessful(pullResult.status)) {
      await metadataDao.setValue(
        SyncMetadataKeys.lastPullSuccessAt,
        successAt.toIso8601String(),
      );
    }
    if (_isSuccessful(pushResult.status) &&
        _isPullSuccessful(pullResult.status)) {
      await metadataDao.setValue(
        SyncMetadataKeys.lastSyncSuccessAt,
        successAt.toIso8601String(),
      );
    }

    final refreshed = await _loadState(
      lastResult: Phase6ManualPushResult.fromRunResult(pushResult),
      lastPullResult: Phase7ManualPullResult.fromRunResult(pullResult),
    );
    state = AsyncData(refreshed);
  }

  Future<Phase6ManualPushState> _loadState({
    Phase6ManualPushResult? lastResult,
    Phase7ManualPullResult? lastPullResult,
  }) async {
    final metadataDao = ref.read(syncMetadataDaoProvider);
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
      lastPullCursor: await metadataDao.getValue(
        SyncMetadataKeys.lastPullCursor,
      ),
      lastResult: lastResult ?? state.asData?.value.lastResult,
      lastPullResult: lastPullResult ?? state.asData?.value.lastPullResult,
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
    const maxLength = 180;
    const jwtPrefix =
        'ey'
        'J';
    const supabaseSecretPrefix =
        'sb_'
        'secret_';
    final redacted = trimmed.replaceAll(
      RegExp(
        '($jwtPrefix[A-Za-z0-9._-]{16,}|'
        '$supabaseSecretPrefix[A-Za-z0-9._-]+)',
      ),
      '<redacted>',
    );
    if (redacted.length <= maxLength) return redacted;
    return '${redacted.substring(0, maxLength)}...';
  }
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
