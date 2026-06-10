import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:islamic_amal_tracker_v2/core/auth/data/supabase_auth_repository.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/phase6_manual_push_controller.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/sync_metadata_repository.dart';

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
  Completer<void>? _syncCompleter;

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
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(seconds: 3), () {
      requestSync();
    });
  }

  Future<void> _quickPushIfPending() async {
    if (_isSyncing) return;

    final currentUser = _ref.read(authRepositoryProvider).currentUser;
    if (currentUser == null) return;

    try {
      final count = await _ref
          .read(syncOutboxDaoProvider)
          .countPendingOperations();
      if (count == 0) return;

      final connectivityResult = await Connectivity().checkConnectivity();
      if (!connectivityResult.any((r) => r != ConnectivityResult.none)) return;

      // Re-check after awaits
      if (_isSyncing) return;

      _isSyncing = true;
      try {
        await _ref.read(syncRunPushOnceProvider)();
      } finally {
        _isSyncing = false;
      }
    } catch (e) {
      debugPrint('Quick push error: $e');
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
    if (_isSyncing) {
      return _syncCompleter?.future;
    }

    final currentUser = _ref.read(authRepositoryProvider).currentUser;
    if (currentUser == null) return;

    _isSyncing = true;
    _syncCompleter = Completer<void>();

    final startedAt = DateTime.now().toUtc().toIso8601String();
    await _safeSetMetadata('last_auto_sync_started_at', startedAt);
    await _safeSetMetadata('last_auto_sync_finished_at', null);

    try {
      // 1. Push pending local changes
      try {
        final pushResult = await _ref.read(syncRunPushOnceProvider)();
        await _safeSetMetadata('last_auto_push_status', pushResult.status.name);
        await _safeSetMetadata(
          'last_auto_push_accepted_count',
          pushResult.acceptedCount.toString(),
        );
        await _safeSetMetadata(
          'last_auto_push_rejected_count',
          pushResult.rejectedCount.toString(),
        );
        await _safeSetMetadata(
          'last_auto_push_conflict_count',
          pushResult.conflictCount.toString(),
        );
        await _safeSetMetadata('last_auto_push_error', pushResult.errorMessage);
        await _safeSetMetadata('last_push_error', pushResult.errorMessage);
      } catch (e) {
        final errorStr = e.toString();
        final sanitized = errorStr.length > 200
            ? errorStr.substring(0, 200)
            : errorStr;
        await _safeSetMetadata('last_auto_push_status', 'failed_exception');
        await _safeSetMetadata('last_auto_push_error', sanitized);
        await _safeSetMetadata('last_push_error', sanitized);
        // Do not return here. Still try to pull.
      }

      // 2. Pull remote changes
      try {
        final pullResult = await _ref.read(syncRunPullOnceProvider)();
        await _safeSetMetadata('last_auto_pull_status', pullResult.status.name);
        await _safeSetMetadata(
          'last_auto_pull_change_count',
          pullResult.changeCount.toString(),
        );
        await _safeSetMetadata('last_auto_pull_error', pullResult.errorMessage);
        await _safeSetMetadata('last_pull_error', pullResult.errorMessage);
      } catch (e) {
        final errorStr = e.toString();
        final sanitized = errorStr.length > 200
            ? errorStr.substring(0, 200)
            : errorStr;
        await _safeSetMetadata('last_auto_pull_status', 'failed_exception');
        await _safeSetMetadata('last_auto_pull_error', sanitized);
        await _safeSetMetadata('last_pull_error', sanitized);
      }
    } finally {
      final finishedAt = DateTime.now().toUtc().toIso8601String();
      await _safeSetMetadata('last_auto_sync_finished_at', finishedAt);

      _isSyncing = false;
      _syncCompleter?.complete();
      _syncCompleter = null;
    }
  }
}
