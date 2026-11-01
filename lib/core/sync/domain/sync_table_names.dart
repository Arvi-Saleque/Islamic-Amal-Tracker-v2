abstract final class SyncTableNames {
  const SyncTableNames._();

  static const String prayerLogs = 'prayer_logs';
  static const String trackerCategories = 'tracker_categories';
  static const String trackerItems = 'tracker_items';
  static const String dailyAmalLogs = 'daily_amal_logs';
  static const String dhikrItems = 'dhikr_items';
  static const String dhikrLogs = 'dhikr_logs';
  static const String readingItems = 'reading_items';
  static const String readingLogs = 'reading_logs';
  static const String reflectionLogs = 'reflection_logs';
  static const String kazaTrackers = 'kaza_trackers';
  static const String kazaLogs = 'kaza_logs';
  static const String reminderCategories = 'reminder_categories';
  static const String reminderRules = 'reminder_rules';
  static const String duaUserStates = 'dua_user_states';
  static const String appSettings = 'app_settings';
  static const String lifeCategories = 'life_categories';
  static const String planBlocks = 'plan_blocks';
  static const String blockDayStatuses = 'block_day_statuses';
  static const String goals = 'goals';
  static const String goalMilestones = 'goal_milestones';
  static const String planTasks = 'plan_tasks';
  static const String weeklyReviews = 'weekly_reviews';
  static const String focusSessions = 'focus_sessions';

  static const Set<String> all = {
    prayerLogs,
    trackerCategories,
    trackerItems,
    dailyAmalLogs,
    dhikrItems,
    dhikrLogs,
    readingItems,
    readingLogs,
    reflectionLogs,
    kazaTrackers,
    kazaLogs,
    reminderCategories,
    reminderRules,
    duaUserStates,
    appSettings,
    lifeCategories,
    planBlocks,
    blockDayStatuses,
    goals,
    goalMilestones,
    planTasks,
    weeklyReviews,
    focusSessions,
  };

  static bool isAllowed(String tableName) {
    return all.contains(tableName);
  }
}
