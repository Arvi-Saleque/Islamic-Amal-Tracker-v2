import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../sync/application/app_sync_service.dart';
import '../../sync/application/phase6_manual_push_controller.dart';
import '../../sync/application/sync_engine.dart';

abstract interface class LogoutSyncBoundary {
  Future<void> pauseAndDrain();
  void resume();
}

final logoutSyncBoundaryProvider = Provider<LogoutSyncBoundary>((ref) {
  return AppSyncLogoutBoundary(
    ref.read(appSyncServiceProvider),
    ref.read(syncEngineProvider),
  );
});

class AppSyncLogoutBoundary implements LogoutSyncBoundary {
  const AppSyncLogoutBoundary(this._service, this._engine);

  final AppSyncService _service;
  final SyncEngine _engine;

  @override
  Future<void> pauseAndDrain() async {
    // Pause both auto sync and manual/direct engine calls before inspecting
    // the outbox. A pull already in progress may still write account rows.
    final appDrain = _service.pauseForSignOut();
    try {
      await _engine.pauseForSignOut();
      await appDrain;
    } catch (_) {
      resume();
      rethrow;
    }
  }

  @override
  void resume() {
    _engine.resumeAfterSignOutAttempt();
    _service.resumeAfterSignOutAttempt();
  }
}
