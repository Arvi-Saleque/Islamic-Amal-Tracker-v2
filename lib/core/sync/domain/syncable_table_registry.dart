import 'sync_enums.dart';

final class SyncableTableDefinition {
  const SyncableTableDefinition({
    required this.table,
    required this.wireName,
    required this.requiredForBackendMvp,
    required this.containsSensitiveUserContent,
    required this.requiresPostRestoreRebuild,
  });

  final SyncableTable table;
  final String wireName;
  final bool requiredForBackendMvp;
  final bool containsSensitiveUserContent;
  final bool requiresPostRestoreRebuild;
}

final class SyncableTableRegistry {
  const SyncableTableRegistry._();

  static const requiredTables = <SyncableTableDefinition>[
    SyncableTableDefinition(
      table: SyncableTable.prayerLogs,
      wireName: 'prayer_logs',
      requiredForBackendMvp: true,
      containsSensitiveUserContent: false,
      requiresPostRestoreRebuild: true,
    ),
    SyncableTableDefinition(
      table: SyncableTable.trackerCategories,
      wireName: 'tracker_categories',
      requiredForBackendMvp: true,
      containsSensitiveUserContent: false,
      requiresPostRestoreRebuild: false,
    ),
    SyncableTableDefinition(
      table: SyncableTable.trackerItems,
      wireName: 'tracker_items',
      requiredForBackendMvp: true,
      containsSensitiveUserContent: false,
      requiresPostRestoreRebuild: false,
    ),
    SyncableTableDefinition(
      table: SyncableTable.dailyAmalLogs,
      wireName: 'daily_amal_logs',
      requiredForBackendMvp: true,
      containsSensitiveUserContent: false,
      requiresPostRestoreRebuild: true,
    ),
    SyncableTableDefinition(
      table: SyncableTable.dhikrItems,
      wireName: 'dhikr_items',
      requiredForBackendMvp: true,
      containsSensitiveUserContent: false,
      requiresPostRestoreRebuild: false,
    ),
    SyncableTableDefinition(
      table: SyncableTable.dhikrLogs,
      wireName: 'dhikr_logs',
      requiredForBackendMvp: true,
      containsSensitiveUserContent: false,
      requiresPostRestoreRebuild: true,
    ),
    SyncableTableDefinition(
      table: SyncableTable.readingItems,
      wireName: 'reading_items',
      requiredForBackendMvp: true,
      containsSensitiveUserContent: false,
      requiresPostRestoreRebuild: false,
    ),
    SyncableTableDefinition(
      table: SyncableTable.readingLogs,
      wireName: 'reading_logs',
      requiredForBackendMvp: true,
      containsSensitiveUserContent: false,
      requiresPostRestoreRebuild: true,
    ),
    SyncableTableDefinition(
      table: SyncableTable.reflectionLogs,
      wireName: 'reflection_logs',
      requiredForBackendMvp: true,
      containsSensitiveUserContent: true,
      requiresPostRestoreRebuild: false,
    ),
    SyncableTableDefinition(
      table: SyncableTable.kazaTrackers,
      wireName: 'kaza_trackers',
      requiredForBackendMvp: true,
      containsSensitiveUserContent: false,
      requiresPostRestoreRebuild: false,
    ),
    SyncableTableDefinition(
      table: SyncableTable.kazaLogs,
      wireName: 'kaza_logs',
      requiredForBackendMvp: true,
      containsSensitiveUserContent: false,
      requiresPostRestoreRebuild: false,
    ),
    SyncableTableDefinition(
      table: SyncableTable.reminderCategories,
      wireName: 'reminder_categories',
      requiredForBackendMvp: true,
      containsSensitiveUserContent: false,
      requiresPostRestoreRebuild: true,
    ),
    SyncableTableDefinition(
      table: SyncableTable.reminderRules,
      wireName: 'reminder_rules',
      requiredForBackendMvp: true,
      containsSensitiveUserContent: false,
      requiresPostRestoreRebuild: true,
    ),
    SyncableTableDefinition(
      table: SyncableTable.duaUserStates,
      wireName: 'dua_user_states',
      requiredForBackendMvp: true,
      containsSensitiveUserContent: false,
      requiresPostRestoreRebuild: false,
    ),
    SyncableTableDefinition(
      table: SyncableTable.lifeCategories,
      wireName: 'life_categories',
      requiredForBackendMvp: true,
      containsSensitiveUserContent: false,
      requiresPostRestoreRebuild: false,
    ),
    SyncableTableDefinition(
      table: SyncableTable.planBlocks,
      wireName: 'plan_blocks',
      requiredForBackendMvp: true,
      containsSensitiveUserContent: false,
      requiresPostRestoreRebuild: false,
    ),
    SyncableTableDefinition(
      table: SyncableTable.blockDayStatuses,
      wireName: 'block_day_statuses',
      requiredForBackendMvp: true,
      containsSensitiveUserContent: false,
      requiresPostRestoreRebuild: false,
    ),
    SyncableTableDefinition(
      table: SyncableTable.goals,
      wireName: 'goals',
      requiredForBackendMvp: true,
      containsSensitiveUserContent: false,
      requiresPostRestoreRebuild: false,
    ),
    SyncableTableDefinition(
      table: SyncableTable.goalMilestones,
      wireName: 'goal_milestones',
      requiredForBackendMvp: true,
      containsSensitiveUserContent: false,
      requiresPostRestoreRebuild: false,
    ),
    SyncableTableDefinition(
      table: SyncableTable.planTasks,
      wireName: 'plan_tasks',
      requiredForBackendMvp: true,
      containsSensitiveUserContent: false,
      requiresPostRestoreRebuild: false,
    ),
    SyncableTableDefinition(
      table: SyncableTable.weeklyReviews,
      wireName: 'weekly_reviews',
      requiredForBackendMvp: true,
      containsSensitiveUserContent: true,
      requiresPostRestoreRebuild: false,
    ),
    SyncableTableDefinition(
      table: SyncableTable.focusSessions,
      wireName: 'focus_sessions',
      requiredForBackendMvp: true,
      containsSensitiveUserContent: false,
      requiresPostRestoreRebuild: false,
    ),
    SyncableTableDefinition(
      table: SyncableTable.appSettings,
      wireName: 'app_settings',
      requiredForBackendMvp: true,
      containsSensitiveUserContent: false,
      requiresPostRestoreRebuild: true,
    ),
  ];

  static const optionalLaterTables = <SyncableTableDefinition>[
    SyncableTableDefinition(
      table: SyncableTable.prayerTimeCache,
      wireName: 'prayer_time_cache',
      requiredForBackendMvp: false,
      containsSensitiveUserContent: false,
      requiresPostRestoreRebuild: false,
    ),
  ];

  static const allKnownTables = <SyncableTableDefinition>[
    ...requiredTables,
    ...optionalLaterTables,
  ];

  static final Map<String, SyncableTableDefinition> _tablesByWireName =
      _buildTablesByWireName();

  static SyncableTableDefinition byWireName(String wireName) {
    final definition = _tablesByWireName[wireName];
    if (definition == null) {
      throw ArgumentError.value(
        wireName,
        'wireName',
        'Unknown syncable table wire name.',
      );
    }

    return definition;
  }

  static Map<String, SyncableTableDefinition> _buildTablesByWireName() {
    final tablesByWireName = <String, SyncableTableDefinition>{};

    for (final definition in allKnownTables) {
      final previous = tablesByWireName[definition.wireName];
      if (previous != null) {
        throw StateError(
          'Duplicate syncable table wire name: ${definition.wireName}.',
        );
      }

      tablesByWireName[definition.wireName] = definition;
    }

    return Map.unmodifiable(tablesByWireName);
  }
}
