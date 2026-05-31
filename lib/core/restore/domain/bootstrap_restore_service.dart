import 'restore_result.dart';

/// Boundary for bootstrap restore after reinstall or new-device login.
///
/// A future implementation must restore cloud data into local Drift before the
/// app treats that data as available. App screens still read from Drift after
/// restore; they must not switch to backend reads.
///
/// After restore, the app must rebuild runtime state derived from local data:
/// dashboard cache, habit insights, reminder schedules, prayer-relative alarms,
/// Android widgets, and providers/app state.
abstract interface class BootstrapRestoreService {
  Future<RestoreResult> restoreForCurrentUser({
    required String userId,
    required String deviceId,
    required bool freshInstall,
  });
}
