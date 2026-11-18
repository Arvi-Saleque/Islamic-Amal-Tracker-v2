import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:islamic_amal_tracker_v2/core/auth/data/supabase_auth_repository.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/phase6_manual_push_controller.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/item_metadata_repair.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_engine.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_account_generation.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/sync_metadata_repository.dart';
import 'package:islamic_amal_tracker_v2/core/utils/log_sanitizer.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';

enum AutoSyncHealthStatus { unknown, running, succeeded, deferred, failed }

final class AutoSyncHealth {
  const AutoSyncHealth({required this.status, this.errorMessage});

  const AutoSyncHealth.unknown() : this(status: AutoSyncHealthStatus.unknown);

  final AutoSyncHealthStatus status;
  final String? errorMessage;
}

final autoSyncHealthProvider = Provider<AutoSyncHealth>((ref) {
  final syncState = ref.watch(phase6ManualPushControllerProvider);
  return syncState.when(
    data: (value) => AutoSyncHealth(
      status: switch (value.lastAutoSyncStatus) {
        'running' => AutoSyncHealthStatus.running,
        'succeeded' => AutoSyncHealthStatus.succeeded,
        'deferred' => AutoSyncHealthStatus.deferred,
        'failed' => AutoSyncHealthStatus.failed,
        _ => AutoSyncHealthStatus.unknown,
      },
      errorMessage: value.lastAutoSyncError,
    ),
    error: (_, _) => const AutoSyncHealth.unknown(),
    loading: () => const AutoSyncHealth.unknown(),
  );
});

final appSyncServiceProvider = Provider<AppSyncService>((ref) {
  final service = AppSyncService(ref);
  ref.onDispose(service.dispose);
  return service;
});

class AppSyncService with WidgetsBindingObserver {
  AppSyncService(this._ref) {
    WidgetsBinding.instance.addObserver(this);

    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      results,
    ) {
      if (results.any((r) => r != ConnectivityResult.none)) {
        requestSync();
      }
    });

    _outboxSubscription = _ref
        .watch(syncOutboxDaoProvider)
        .watchPendingCount()
        .listen((count) {
          if (count > 0) {
            scheduleDebouncedSync();
          }
        });
  }

  final Ref _ref;
  StreamSubscription? _connectivitySubscription;
  StreamSubscription? _outboxSubscription;
  Timer? _debounceTimer;
  bool _isSyncing = false;
  bool _pausedForSignOut = false;
  Completer<void>? _syncCompleter;

  Future<void> pauseForSignOut() async {
    _pausedForSignOut = true;
    _debounceTimer?.cancel();
    while (_isSyncing) {
      await _syncCompleter?.future;
    }
  }

  void resumeAfterSignOutAttempt() {
    _pausedForSignOut = false;
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connectivitySubscription?.cancel();
    _outboxSubscription?.cancel();
    _debounceTimer?.cancel();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      requestSync();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _quickPushIfPending();
    }
  }

  void scheduleDebouncedSync() {
    if (_pausedForSignOut) return;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(seconds: 3), () {
      requestSync();
    });
  }

  Future<void> _quickPushIfPending() async {
    if (_isSyncing || _pausedForSignOut) return;

    final currentUser = _ref.read(authRepositoryProvider).currentUser;
    if (currentUser == null) return;
    final account = _ref
        .read(syncAccountGenerationProvider)
        .capture(currentUser.id);

    try {
      final count = await _ref
          .read(syncOutboxDaoProvider)
          .countPendingOperations();
      if (!_isCurrent(account)) return;
      if (count == 0) return;

      final connectivityResult = await Connectivity().checkConnectivity();
      if (!_isCurrent(account)) return;
      if (!connectivityResult.any((r) => r != ConnectivityResult.none)) return;

      // Re-check after awaits
      if (_isSyncing || _pausedForSignOut) return;

      _isSyncing = true;
      _syncCompleter = Completer<void>();
      try {
        final result = await _ref.read(syncRunPushOnceProvider)();
        if (!_isCurrent(account)) return;
        final errorMessage = _safeErrorMessageOrNull(result.errorMessage);
        await _safeSetMetadata(
          SyncMetadataKeys.lastAutoPushStatus,
          result.status.name,
        );
        await _safeSetMetadata(
          SyncMetadataKeys.lastAutoPushError,
          errorMessage,
        );
        await _safeSetMetadata(SyncMetadataKeys.lastPushError, errorMessage);
        if (result.hasMore) {
          scheduleDebouncedSync();
        }
        if (result.status == SyncPushRunStatus.failed) {
          await _recordAutoSyncFailure(
            errorMessage ?? 'Cloud sync failed during push.',
          );
        } else if (_isDeferredPushStatus(result.status)) {
          await _safeSetMetadata(
            SyncMetadataKeys.lastAutoSyncStatus,
            'deferred',
          );
        }
      } finally {
        _isSyncing = false;
        _syncCompleter?.complete();
        _syncCompleter = null;
      }
    } catch (e) {
      if (!_isCurrent(account)) return;
      final message = _safeErrorMessage(e);
      await _safeSetMetadata(
        SyncMetadataKeys.lastAutoPushStatus,
        'failed_exception',
      );
      await _safeSetMetadata(SyncMetadataKeys.lastAutoPushError, message);
      await _safeSetMetadata(SyncMetadataKeys.lastPushError, message);
      await _recordAutoSyncFailure(message);
      debugPrint('Quick push error: $message');
    }
  }

  Future<void> _safeSetMetadata(String key, String? value) async {
    try {
      await _ref
          .read(syncMetadataRepositoryProvider)
          .setMetadataValue(key, value);
    } catch (_) {}
  }

  Future<void> requestSync() async {
    if (_pausedForSignOut) return;
    if (_isSyncing) {
      return _syncCompleter?.future;
    }

    final currentUser = _ref.read(authRepositoryProvider).currentUser;
    if (currentUser == null) return;
    final account = _ref
        .read(syncAccountGenerationProvider)
        .capture(currentUser.id);

    _isSyncing = true;
    _syncCompleter = Completer<void>();

    final startedAt = DateTime.now().toUtc().toIso8601String();
    await _safeSetMetadata(SyncMetadataKeys.lastAutoSyncStartedAt, startedAt);
    await _safeSetMetadata(SyncMetadataKeys.lastAutoSyncFinishedAt, null);
    await _safeSetMetadata(SyncMetadataKeys.lastAutoSyncStatus, 'running');
    await _safeSetMetadata(SyncMetadataKeys.lastAutoSyncError, null);

    SyncPushRunStatus? pushStatus;
    SyncPullRunStatus? pullStatus;
    String? pushError;
    String? pullError;
    bool hasMoreWork = false;

    try {
      if (!_isCurrent(account)) return;
      // 1. Push pending local changes
      try {
        final pushResult = await _ref.read(syncRunPushOnceProvider)();
        if (!_isCurrent(account)) return;
        pushStatus = pushResult.status;
        pushError = _safeErrorMessageOrNull(pushResult.errorMessage);
        if (pushResult.hasMore) {
          hasMoreWork = true;
        }
        await _safeSetMetadata(
          SyncMetadataKeys.lastAutoPushStatus,
          pushResult.status.name,
        );
        await _safeSetMetadata(
          SyncMetadataKeys.lastAutoPushAcceptedCount,
          pushResult.acceptedCount.toString(),
        );
        await _safeSetMetadata(
          SyncMetadataKeys.lastAutoPushRejectedCount,
          pushResult.rejectedCount.toString(),
        );
        await _safeSetMetadata(
          SyncMetadataKeys.lastAutoPushConflictCount,
          pushResult.conflictCount.toString(),
        );
        await _safeSetMetadata(SyncMetadataKeys.lastAutoPushError, pushError);
        await _safeSetMetadata(SyncMetadataKeys.lastPushError, pushError);
      } catch (e) {
        if (!_isCurrent(account)) return;
        pushStatus = SyncPushRunStatus.failed;
        pushError = _safeErrorMessage(e);
        await _safeSetMetadata(
          SyncMetadataKeys.lastAutoPushStatus,
          'failed_exception',
        );
        await _safeSetMetadata(SyncMetadataKeys.lastAutoPushError, pushError);
        await _safeSetMetadata(SyncMetadataKeys.lastPushError, pushError);
        // Do not return here. Still try to pull.
      }

      // 2. Pull remote changes
      if (!_isCurrent(account)) return;
      try {
        final pullResult = await _ref.read(syncRunPullOnceProvider)();
        if (!_isCurrent(account)) return;
        pullStatus = pullResult.status;
        pullError = _safeErrorMessageOrNull(pullResult.errorMessage);
        if (pullResult.hasMore) {
          hasMoreWork = true;
        }
        await _safeSetMetadata(
          SyncMetadataKeys.lastAutoPullStatus,
          pullResult.status.name,
        );
        await _safeSetMetadata(
          SyncMetadataKeys.lastAutoPullChangeCount,
          pullResult.changeCount.toString(),
        );
        await _safeSetMetadata(SyncMetadataKeys.lastAutoPullError, pullError);
        await _safeSetMetadata(SyncMetadataKeys.lastPullError, pullError);
      } catch (e) {
        if (!_isCurrent(account)) return;
        pullStatus = SyncPullRunStatus.failed;
        pullError = _safeErrorMessage(e);
        await _safeSetMetadata(
          SyncMetadataKeys.lastAutoPullStatus,
          'failed_exception',
        );
        await _safeSetMetadata(SyncMetadataKeys.lastAutoPullError, pullError);
        await _safeSetMetadata(SyncMetadataKeys.lastPullError, pullError);
      }

      // 3. One-time repair of item metadata lost before 2026-11-17
      // (CLAUDE.md section 82). It only enqueues; the next sync pushes.
      if (!_isCurrent(account)) return;
      if (pushStatus != SyncPushRunStatus.failed &&
          (pullStatus == SyncPullRunStatus.pulled ||
              pullStatus == SyncPullRunStatus.noOp)) {
        try {
          await _ref.read(syncRunItemMetadataRepairProvider)(account.userId);
        } catch (e) {
          debugPrint('Item metadata repair error: ${_safeErrorMessage(e)}');
        }
      }

      final health = _classifyAutoSync(
        pushStatus: pushStatus,
        pullStatus: pullStatus,
        pushError: pushError,
        pullError: pullError,
      );
      await _safeSetMetadata(
        SyncMetadataKeys.lastAutoSyncStatus,
        health.status.name,
      );
      await _safeSetMetadata(
        SyncMetadataKeys.lastAutoSyncError,
        health.errorMessage,
      );
      if (hasMoreWork) {
        scheduleDebouncedSync();
      }
    } finally {
      if (_isCurrent(account)) {
        final finishedAt = DateTime.now().toUtc().toIso8601String();
        await _safeSetMetadata(
          SyncMetadataKeys.lastAutoSyncFinishedAt,
          finishedAt,
        );
      }

      _isSyncing = false;
      _syncCompleter?.complete();
      _syncCompleter = null;
    }
  }

  bool _isCurrent(SyncAccountSnapshot account) {
    return _ref.read(syncAccountGenerationProvider).isCurrent(account) &&
        _ref.read(authRepositoryProvider).currentUser?.id == account.userId;
  }

  AutoSyncHealth _classifyAutoSync({
    required SyncPushRunStatus? pushStatus,
    required SyncPullRunStatus? pullStatus,
    required String? pushError,
    required String? pullError,
  }) {
    if (pushStatus == SyncPushRunStatus.failed ||
        pullStatus == SyncPullRunStatus.failed) {
      final messages = <String>[
        if (pushError != null) 'Push: $pushError',
        if (pullError != null) 'Pull: $pullError',
      ];
      return AutoSyncHealth(
        status: AutoSyncHealthStatus.failed,
        errorMessage: messages.isEmpty
            ? 'Cloud sync could not complete.'
            : _safeErrorMessage(messages.join(' ')),
      );
    }

    if (_isDeferredPushStatus(pushStatus) ||
        _isDeferredPullStatus(pullStatus)) {
      return const AutoSyncHealth(status: AutoSyncHealthStatus.deferred);
    }

    return const AutoSyncHealth(status: AutoSyncHealthStatus.succeeded);
  }

  bool _isDeferredPushStatus(SyncPushRunStatus? status) {
    return status == SyncPushRunStatus.skippedNoAuth ||
        status == SyncPushRunStatus.skippedNoDeviceId ||
        status == SyncPushRunStatus.skippedOffline ||
        status == SyncPushRunStatus.skippedStaleAccount;
  }

  bool _isDeferredPullStatus(SyncPullRunStatus? status) {
    return status == SyncPullRunStatus.skippedNoAuth ||
        status == SyncPullRunStatus.skippedNoDeviceId ||
        status == SyncPullRunStatus.skippedOffline ||
        status == SyncPullRunStatus.skippedStaleAccount;
  }

  Future<void> _recordAutoSyncFailure(Object error) async {
    final message = _safeErrorMessage(error);
    await _safeSetMetadata(SyncMetadataKeys.lastAutoSyncStatus, 'failed');
    await _safeSetMetadata(SyncMetadataKeys.lastAutoSyncError, message);
    await _safeSetMetadata(
      SyncMetadataKeys.lastAutoSyncFinishedAt,
      DateTime.now().toUtc().toIso8601String(),
    );
  }

  String? _safeErrorMessageOrNull(String? error) {
    if (error == null || error.trim().isEmpty) return null;
    return _safeErrorMessage(error);
  }

  String _safeErrorMessage(Object error) {
    final sanitized = LogSanitizer.sanitizeString(error.toString());
    return sanitized.length > 200
        ? '${sanitized.substring(0, 197)}...'
        : sanitized;
  }
}
