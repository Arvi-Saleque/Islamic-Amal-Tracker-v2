import '../database/database_enums.dart';

final class LocalSyncTableMapping {
  const LocalSyncTableMapping({
    required this.wireTableName,
    required this.localTableName,
    this.discriminatorField,
    this.discriminatorValue,
  });

  final String wireTableName;
  final String localTableName;
  final String? discriminatorField;
  final String? discriminatorValue;

  // Getters for compatibility with Phase 1 tests/usage
  String get wireName => wireTableName;
  String? get localSectionValue => discriminatorValue;
  bool get requiresSectionFilter => discriminatorValue != null;
}

final class LocalSyncTableMappings {
  const LocalSyncTableMappings._();

  static const appSettings = LocalSyncTableMapping(
    wireTableName: 'app_settings',
    localTableName: 'app_settings',
  );
  static const prayerLogs = LocalSyncTableMapping(
    wireTableName: 'prayer_logs',
    localTableName: 'prayer_logs',
  );
  static const trackerCategories = LocalSyncTableMapping(
    wireTableName: 'tracker_categories',
    localTableName: 'tracker_categories',
  );
  static const trackerItems = LocalSyncTableMapping(
    wireTableName: 'tracker_items',
    localTableName: 'tracker_items',
  );
  static const dailyAmalLogs = LocalSyncTableMapping(
    wireTableName: 'daily_amal_logs',
    localTableName: 'daily_amal_logs',
  );
  static const dhikrItems = LocalSyncTableMapping(
    wireTableName: 'dhikr_items',
    localTableName: 'tracker_items',
    discriminatorField: 'section',
    discriminatorValue: 'dhikr',
  );
  static const dhikrLogs = LocalSyncTableMapping(
    wireTableName: 'dhikr_logs',
    localTableName: 'dhikr_logs',
  );
  static const readingItems = LocalSyncTableMapping(
    wireTableName: 'reading_items',
    localTableName: 'tracker_items',
    discriminatorField: 'section',
    discriminatorValue: 'reading',
  );
  static const readingLogs = LocalSyncTableMapping(
    wireTableName: 'reading_logs',
    localTableName: 'reading_logs',
  );
  static const reflectionLogs = LocalSyncTableMapping(
    wireTableName: 'reflection_logs',
    localTableName: 'gunah_logs',
  );
  static const kazaTrackers = LocalSyncTableMapping(
    wireTableName: 'kaza_trackers',
    localTableName: 'kaza_trackers',
  );
  static const kazaLogs = LocalSyncTableMapping(
    wireTableName: 'kaza_logs',
    localTableName: 'kaza_logs',
  );
  static const reminderCategories = LocalSyncTableMapping(
    wireTableName: 'reminder_categories',
    localTableName: 'reminder_categories',
  );
  static const reminderRules = LocalSyncTableMapping(
    wireTableName: 'reminder_rules',
    localTableName: 'reminder_rules',
  );
  static const duaUserStates = LocalSyncTableMapping(
    wireTableName: 'dua_user_states',
    localTableName: 'dua_user_states',
  );
  static const lifeCategories = LocalSyncTableMapping(
    wireTableName: 'life_categories',
    localTableName: 'life_categories',
  );
  static const planBlocks = LocalSyncTableMapping(
    wireTableName: 'plan_blocks',
    localTableName: 'plan_blocks',
  );
  static const blockDayStatuses = LocalSyncTableMapping(
    wireTableName: 'block_day_statuses',
    localTableName: 'block_day_statuses',
  );
  static const goals = LocalSyncTableMapping(
    wireTableName: 'goals',
    localTableName: 'goals',
  );
  static const goalMilestones = LocalSyncTableMapping(
    wireTableName: 'goal_milestones',
    localTableName: 'goal_milestones',
  );
  static const planTasks = LocalSyncTableMapping(
    wireTableName: 'plan_tasks',
    localTableName: 'plan_tasks',
  );
  static const weeklyReviews = LocalSyncTableMapping(
    wireTableName: 'weekly_reviews',
    localTableName: 'weekly_reviews',
  );
  static const focusSessions = LocalSyncTableMapping(
    wireTableName: 'focus_sessions',
    localTableName: 'focus_sessions',
  );

  static const requiredMappings = <LocalSyncTableMapping>[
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
  ];

  static List<LocalSyncTableMapping> get allRequiredMappings =>
      requiredMappings;

  static final Map<String, LocalSyncTableMapping> _byWireName =
      Map.unmodifiable({
        for (final mapping in requiredMappings) mapping.wireTableName: mapping,
      });

  static LocalSyncTableMapping? resolve(String wireTableName) {
    return _byWireName[wireTableName];
  }

  static bool supports(String wireTableName) {
    return _byWireName.containsKey(wireTableName);
  }

  static LocalSyncTableMapping requireResolve(String wireTableName) {
    final mapping = resolve(wireTableName);
    if (mapping == null) {
      throw ArgumentError.value(
        wireTableName,
        'wireTableName',
        'Unknown local sync table wire name.',
      );
    }
    return mapping;
  }

  // Compatibility helper matching requireResolve
  static LocalSyncTableMapping byWireName(String wireName) {
    return requireResolve(wireName);
  }

  static bool trackerItemMatchesWireName({
    required String wireName,
    required String section,
  }) {
    final mapping = resolve(wireName);
    if (mapping == null) return false;
    final localSectionValue = mapping.discriminatorValue;
    if (localSectionValue == null) return true;
    return section == localSectionValue;
  }

  static String logicalWireNameForTrackerSection(String section) {
    if (section == TrackerSection.dhikr.value) return dhikrItems.wireTableName;
    if (section == TrackerSection.reading.value) {
      return readingItems.wireTableName;
    }
    return trackerItems.wireTableName;
  }
}
