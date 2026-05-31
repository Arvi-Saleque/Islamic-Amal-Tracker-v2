import '../database/database_enums.dart';

final class LocalSyncTableMapping {
  const LocalSyncTableMapping({
    required this.wireName,
    required this.localTableName,
    this.localSectionValue,
  });

  final String wireName;
  final String localTableName;
  final String? localSectionValue;

  bool get requiresSectionFilter => localSectionValue != null;
}

final class LocalSyncTableMappings {
  const LocalSyncTableMappings._();

  static const appSettings = LocalSyncTableMapping(
    wireName: 'app_settings',
    localTableName: 'app_settings',
  );
  static const prayerLogs = LocalSyncTableMapping(
    wireName: 'prayer_logs',
    localTableName: 'prayer_logs',
  );
  static const trackerCategories = LocalSyncTableMapping(
    wireName: 'tracker_categories',
    localTableName: 'tracker_categories',
  );
  static const trackerItems = LocalSyncTableMapping(
    wireName: 'tracker_items',
    localTableName: 'tracker_items',
  );
  static const dailyAmalLogs = LocalSyncTableMapping(
    wireName: 'daily_amal_logs',
    localTableName: 'daily_amal_logs',
  );
  static const dhikrItems = LocalSyncTableMapping(
    wireName: 'dhikr_items',
    localTableName: 'tracker_items',
    localSectionValue: 'dhikr',
  );
  static const dhikrLogs = LocalSyncTableMapping(
    wireName: 'dhikr_logs',
    localTableName: 'dhikr_logs',
  );
  static const readingItems = LocalSyncTableMapping(
    wireName: 'reading_items',
    localTableName: 'tracker_items',
    localSectionValue: 'reading',
  );
  static const readingLogs = LocalSyncTableMapping(
    wireName: 'reading_logs',
    localTableName: 'reading_logs',
  );
  static const reflectionLogs = LocalSyncTableMapping(
    wireName: 'reflection_logs',
    localTableName: 'gunah_logs',
  );
  static const kazaTrackers = LocalSyncTableMapping(
    wireName: 'kaza_trackers',
    localTableName: 'kaza_trackers',
  );
  static const kazaLogs = LocalSyncTableMapping(
    wireName: 'kaza_logs',
    localTableName: 'kaza_logs',
  );
  static const reminderCategories = LocalSyncTableMapping(
    wireName: 'reminder_categories',
    localTableName: 'reminder_categories',
  );
  static const reminderRules = LocalSyncTableMapping(
    wireName: 'reminder_rules',
    localTableName: 'reminder_rules',
  );
  static const duaUserStates = LocalSyncTableMapping(
    wireName: 'dua_user_states',
    localTableName: 'dua_user_states',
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
  ];

  static final Map<String, LocalSyncTableMapping> _byWireName =
      Map.unmodifiable({
        for (final mapping in requiredMappings) mapping.wireName: mapping,
      });

  static LocalSyncTableMapping byWireName(String wireName) {
    final mapping = _byWireName[wireName];
    if (mapping == null) {
      throw ArgumentError.value(
        wireName,
        'wireName',
        'Unknown local sync table wire name.',
      );
    }
    return mapping;
  }

  static bool trackerItemMatchesWireName({
    required String wireName,
    required String section,
  }) {
    final mapping = byWireName(wireName);
    final localSectionValue = mapping.localSectionValue;
    if (localSectionValue == null) return true;
    return section == localSectionValue;
  }

  static String logicalWireNameForTrackerSection(String section) {
    if (section == TrackerSection.dhikr.value) return dhikrItems.wireName;
    if (section == TrackerSection.reading.value) return readingItems.wireName;
    return trackerItems.wireName;
  }
}
