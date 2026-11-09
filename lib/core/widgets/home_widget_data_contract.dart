abstract final class HomeWidgetDataContract {
  static const prayerSnapshotKey = 'current_prayer_widget_snapshot_json';
  static const amalSnapshotKey = 'amal_widget_snapshot_json';
  static const dhikirSnapshotKey = 'dhikir_widget_snapshot_json';
  static const routineSnapshotKey = 'routine_widget_snapshot_json';

  static const pendingPrayerActionsKey = 'pending_prayer_widget_actions_json';
  static const pendingAmalActionsKey = 'pending_amal_widget_actions_json';
  static const pendingDhikirActionsKey = 'pending_dhikir_widget_actions_json';
  static const optimisticPrayerSnapshotKey =
      'last_prayer_widget_optimistic_snapshot_json';

  /// Inputs the native prayer widget uses to calculate any day's prayer
  /// windows by itself (location, resolved calculation parameters, labels,
  /// theme). Contains the prayer location, so it is private data.
  static const prayerEngineConfigKey = 'prayer_widget_engine_config_json';

  static const prayerAndroidWidgetQualifiedName =
      'com.amaltracker.app.widgets.CurrentPrayerWidgetProvider';
  static const amalAndroidWidgetQualifiedName =
      'com.amaltracker.app.widgets.DailyAmalWidgetProvider';
  static const dhikirAndroidWidgetQualifiedName =
      'com.amaltracker.app.widgets.DhikirWidgetProvider';
  static const routineAndroidWidgetQualifiedName =
      'com.amaltracker.app.widgets.RoutineWidgetProvider';

  static const privateDataKeys = <String>[
    prayerSnapshotKey,
    amalSnapshotKey,
    dhikirSnapshotKey,
    routineSnapshotKey,
    pendingPrayerActionsKey,
    pendingAmalActionsKey,
    pendingDhikirActionsKey,
    optimisticPrayerSnapshotKey,
    prayerEngineConfigKey,
  ];
}
