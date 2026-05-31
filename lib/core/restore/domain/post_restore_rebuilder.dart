/// Rebuilds runtime state after restored rows are written to local Drift.
///
/// Cloud restore only restores persisted rows. Android alarms are not restored
/// automatically after reinstall, widgets must be refreshed from restored local
/// Drift data, and providers/app state must be invalidated or reloaded after
/// restore.
abstract interface class PostRestoreRebuilder {
  Future<void> rebuildAfterRestore(PostRestoreRebuildRequest request);
}

final class PostRestoreRebuildRequest {
  const PostRestoreRebuildRequest({
    required this.rebuildDashboardCache,
    required this.rebuildHabitInsights,
    required this.rescheduleReminders,
    required this.reschedulePrayerRelativeAlarms,
    required this.refreshAndroidWidgets,
    required this.reloadProviders,
    required this.reason,
  });

  factory PostRestoreRebuildRequest.fullBootstrapRestore() {
    return const PostRestoreRebuildRequest(
      rebuildDashboardCache: true,
      rebuildHabitInsights: true,
      rescheduleReminders: true,
      reschedulePrayerRelativeAlarms: true,
      refreshAndroidWidgets: true,
      reloadProviders: true,
      reason: 'bootstrap_restore',
    );
  }

  final bool rebuildDashboardCache;
  final bool rebuildHabitInsights;
  final bool rescheduleReminders;
  final bool reschedulePrayerRelativeAlarms;
  final bool refreshAndroidWidgets;
  final bool reloadProviders;
  final String reason;
}
