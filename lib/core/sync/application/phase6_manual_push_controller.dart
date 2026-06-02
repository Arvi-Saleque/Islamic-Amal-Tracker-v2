import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/data/supabase_auth_repository.dart';
import '../../supabase/supabase_client_provider.dart';
import '../data/phase6_sync_local_applier.dart';
import '../data/sync_metadata_repository.dart';
import '../domain/phase6_sync_tables.dart';
import '../domain/sync_push_client.dart';
import '../domain/sync_push_models.dart';
import '../infrastructure/connectivity_sync_checker.dart';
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
    outboxDao: ref.watch(syncOutboxDaoProvider),
    localApplier: Phase6SyncLocalApplier(database),
    database: database,
  );
});

final syncRunPushOnceProvider = Provider<Future<SyncPushRunResult> Function()>((
  ref,
) {
  return ref.watch(syncEngineProvider).runPushOnce;
});

final phase6ManualPushControllerProvider =
    AsyncNotifierProvider<Phase6ManualPushController, Phase6ManualPushState>(
      Phase6ManualPushController.new,
    );

final class Phase6ManualPushState {
  const Phase6ManualPushState({
    required this.counts,
    this.lastPushAttemptAt,
    this.lastPushSuccessAt,
    this.lastResult,
  });

  final Phase6OutboxCounts counts;
  final DateTime? lastPushAttemptAt;
  final DateTime? lastPushSuccessAt;
  final Phase6ManualPushResult? lastResult;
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
        SyncMetadataKeys.lastSyncSuccessAt,
        now.toIso8601String(),
      );
    }

    final refreshed = await _loadState(
      lastResult: Phase6ManualPushResult.fromRunResult(result),
    );
    state = AsyncData(refreshed);
  }

  Future<Phase6ManualPushState> _loadState({
    Phase6ManualPushResult? lastResult,
  }) async {
    final metadataDao = ref.read(syncMetadataDaoProvider);
    return Phase6ManualPushState(
      counts: await _loadCounts(),
      lastPushAttemptAt: _parseMetadataTime(
        await metadataDao.getValue(SyncMetadataKeys.lastPushAt),
      ),
      lastPushSuccessAt: _parseMetadataTime(
        await metadataDao.getValue(SyncMetadataKeys.lastSyncSuccessAt),
      ),
      lastResult: lastResult ?? state.asData?.value.lastResult,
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

  DateTime? _parseMetadataTime(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return DateTime.tryParse(value)?.toLocal();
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
