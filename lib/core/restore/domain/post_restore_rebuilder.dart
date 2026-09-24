/// Rebuilds runtime state after restored rows are written to local Drift.
///
/// Cloud restore only restores persisted rows. Android alarms are not restored
/// automatically after reinstall, widgets must be refreshed from restored local
/// Drift data, and providers/app state must be invalidated or reloaded after
/// restore.
abstract interface class PostRestoreRebuilder {
  Future<PostRestoreRebuildResult> rebuildAfterRestore(
    PostRestoreRebuildRequest request,
  );

  Future<PostRestoreRebuildResult> rebuildAfterBootstrapRestore();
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
    this.shouldContinue,
  });

  factory PostRestoreRebuildRequest.fullBootstrapRestore() {
    return const PostRestoreRebuildRequest(
      rebuildDashboardCache: true,
      rebuildHabitInsights: true,
      rescheduleReminders: true,
      reschedulePrayerRelativeAlarms: false,
      refreshAndroidWidgets: true,
      reloadProviders: true,
      reason: 'bootstrap_restore',
    );
  }

  factory PostRestoreRebuildRequest.reminderPullChanges({
    bool Function()? shouldContinue,
  }) {
    return PostRestoreRebuildRequest(
      rebuildDashboardCache: false,
      rebuildHabitInsights: false,
      rescheduleReminders: true,
      reschedulePrayerRelativeAlarms: false,
      refreshAndroidWidgets: true,
      reloadProviders: true,
      reason: 'pull_reminder_changes',
      shouldContinue: shouldContinue,
    );
  }

  final bool rebuildDashboardCache;
  final bool rebuildHabitInsights;
  final bool rescheduleReminders;
  final bool reschedulePrayerRelativeAlarms;
  final bool refreshAndroidWidgets;
  final bool reloadProviders;
  final String reason;
  final bool Function()? shouldContinue;
}

final class PostRestoreRebuildResult {
  const PostRestoreRebuildResult({
    required this.dashboardRebuilt,
    required this.remindersRescheduled,
    required this.prayerAlarmsRescheduled,
    required this.widgetsRefreshed,
    required this.providerInvalidationDone,
    required this.warnings,
  });

  final bool dashboardRebuilt;
  final bool remindersRescheduled;
  final bool prayerAlarmsRescheduled;
  final bool widgetsRefreshed;
  final bool providerInvalidationDone;
  final List<String> warnings;
}
