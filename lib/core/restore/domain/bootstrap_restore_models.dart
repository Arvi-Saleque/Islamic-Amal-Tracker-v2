final class BootstrapRestoreRequest {
  BootstrapRestoreRequest({
    required this.deviceId,
    required this.schemaVersion,
    this.snapshotCursor,
    this.sinceCursor,
  }) {
    if (deviceId.trim().isEmpty) {
      throw ArgumentError.value(deviceId, 'deviceId', 'Must not be empty.');
    }
  }

  final String deviceId;
  final int schemaVersion;
  final String? snapshotCursor;
  final String? sinceCursor;

  Map<String, dynamic> toJson() {
    return {
      'deviceId': deviceId,
      'schemaVersion': schemaVersion,
      if (snapshotCursor != null) 'snapshotCursor': snapshotCursor,
      if (sinceCursor != null) 'sinceCursor': sinceCursor,
    };
  }
}

final class BootstrapRestoreResponse {
  BootstrapRestoreResponse({
    required this.snapshotCursor,
    required this.nextSinceCursor,
    required this.hasMore,
    required this.tables,
  }) {
    if (snapshotCursor.trim().isEmpty) {
      throw ArgumentError.value(
        snapshotCursor,
        'snapshotCursor',
        'Must not be empty.',
      );
    }
  }

  factory BootstrapRestoreResponse.fromJson(Map<String, dynamic> json) {
    try {
      _expectKeys(json, const {
        'snapshotCursor',
        'nextSinceCursor',
        'hasMore',
        'tables',
      }, typeName);
      return BootstrapRestoreResponse(
        snapshotCursor: _readString(json, 'snapshotCursor'),
        nextSinceCursor: _readString(json, 'nextSinceCursor'),
        hasMore: json['hasMore'] == true,
        tables: BootstrapRestoreTables.fromJson(_readMap(json, 'tables')),
      );
    } on InvalidBootstrapRestoreResponseException {
      rethrow;
    } on FormatException catch (error, stackTrace) {
      throw InvalidBootstrapRestoreResponseException(
        'Invalid bootstrap restore response: ${error.message}',
        cause: error,
        stackTrace: stackTrace,
      );
    } on ArgumentError catch (error, stackTrace) {
      throw InvalidBootstrapRestoreResponseException(
        'Invalid bootstrap restore response values.',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  static const typeName = 'BootstrapRestoreResponse';

  final String snapshotCursor;
  final String nextSinceCursor;
  final bool hasMore;
  final BootstrapRestoreTables tables;

  Map<String, dynamic> toJson() {
    return {
      'snapshotCursor': snapshotCursor,
      'nextSinceCursor': nextSinceCursor,
      'hasMore': hasMore,
      'tables': tables.toJson(),
    };
  }
}

final class BootstrapRestoreTables {
  BootstrapRestoreTables({
    required List<Map<String, dynamic>> appSettings,
    required List<Map<String, dynamic>> trackerCategories,
    required List<Map<String, dynamic>> trackerItems,
    required List<Map<String, dynamic>> dailyAmalLogs,
    required List<Map<String, dynamic>> dhikrItems,
    required List<Map<String, dynamic>> dhikrLogs,
    required List<Map<String, dynamic>> readingItems,
    required List<Map<String, dynamic>> readingLogs,
    required List<Map<String, dynamic>> reflectionLogs,
    required List<Map<String, dynamic>> duaUserStates,
    required List<Map<String, dynamic>> prayerLogs,
    required List<Map<String, dynamic>> kazaTrackers,
    required List<Map<String, dynamic>> kazaLogs,
    required List<Map<String, dynamic>> reminderCategories,
    required List<Map<String, dynamic>> reminderRules,
    List<Map<String, dynamic>> lifeCategories = const [],
    List<Map<String, dynamic>> planBlocks = const [],
    List<Map<String, dynamic>> blockDayStatuses = const [],
    List<Map<String, dynamic>> goals = const [],
    List<Map<String, dynamic>> goalMilestones = const [],
    List<Map<String, dynamic>> planTasks = const [],
    List<Map<String, dynamic>> weeklyReviews = const [],
    List<Map<String, dynamic>> focusSessions = const [],
  }) : lifeCategories = _immutableRows(lifeCategories),
       planBlocks = _immutableRows(planBlocks),
       blockDayStatuses = _immutableRows(blockDayStatuses),
       goals = _immutableRows(goals),
       goalMilestones = _immutableRows(goalMilestones),
       planTasks = _immutableRows(planTasks),
       weeklyReviews = _immutableRows(weeklyReviews),
       focusSessions = _immutableRows(focusSessions),
       appSettings = _immutableRows(appSettings),
       trackerCategories = _immutableRows(trackerCategories),
       trackerItems = _immutableRows(trackerItems),
       dailyAmalLogs = _immutableRows(dailyAmalLogs),
       dhikrItems = _immutableRows(dhikrItems),
       dhikrLogs = _immutableRows(dhikrLogs),
       readingItems = _immutableRows(readingItems),
       readingLogs = _immutableRows(readingLogs),
       reflectionLogs = _immutableRows(reflectionLogs),
       duaUserStates = _immutableRows(duaUserStates),
       prayerLogs = _immutableRows(prayerLogs),
       kazaTrackers = _immutableRows(kazaTrackers),
       kazaLogs = _immutableRows(kazaLogs),
       reminderCategories = _immutableRows(reminderCategories),
       reminderRules = _immutableRows(reminderRules);

  factory BootstrapRestoreTables.fromJson(Map<String, dynamic> json) {
    try {
      final supportedKeys = {
        appSettingsKey,
        trackerCategoriesKey,
        trackerItemsKey,
        dailyAmalLogsKey,
        dhikrItemsKey,
        dhikrLogsKey,
        readingItemsKey,
        readingLogsKey,
        reflectionLogsKey,
        duaUserStatesKey,
        prayerLogsKey,
        kazaTrackersKey,
        kazaLogsKey,
        reminderCategoriesKey,
        reminderRulesKey,
        lifeCategoriesKey,
        planBlocksKey,
        blockDayStatusesKey,
        goalsKey,
        goalMilestonesKey,
        planTasksKey,
        weeklyReviewsKey,
        focusSessionsKey,
      };
      final extraKeys = json.keys.toSet().difference(supportedKeys);
      if (extraKeys.isNotEmpty) {
        throw FormatException(
          'Unsupported table keys: ${extraKeys.join(', ')}.',
          json,
        );
      }

      List<Map<String, dynamic>> readRows(String key) {
        final value = json[key];
        if (value == null) return const [];
        return _readRowList(json, key);
      }

      return BootstrapRestoreTables(
        appSettings: readRows(appSettingsKey),
        trackerCategories: readRows(trackerCategoriesKey),
        trackerItems: readRows(trackerItemsKey),
        dailyAmalLogs: readRows(dailyAmalLogsKey),
        dhikrItems: readRows(dhikrItemsKey),
        dhikrLogs: readRows(dhikrLogsKey),
        readingItems: readRows(readingItemsKey),
        readingLogs: readRows(readingLogsKey),
        reflectionLogs: readRows(reflectionLogsKey),
        duaUserStates: readRows(duaUserStatesKey),
        prayerLogs: readRows(prayerLogsKey),
        kazaTrackers: readRows(kazaTrackersKey),
        kazaLogs: readRows(kazaLogsKey),
        reminderCategories: readRows(reminderCategoriesKey),
        reminderRules: readRows(reminderRulesKey),
        lifeCategories: readRows(lifeCategoriesKey),
        planBlocks: readRows(planBlocksKey),
        blockDayStatuses: readRows(blockDayStatusesKey),
        goals: readRows(goalsKey),
        goalMilestones: readRows(goalMilestonesKey),
        planTasks: readRows(planTasksKey),
        weeklyReviews: readRows(weeklyReviewsKey),
        focusSessions: readRows(focusSessionsKey),
      );
    } on InvalidBootstrapRestoreResponseException {
      rethrow;
    } on FormatException catch (error, stackTrace) {
      throw InvalidBootstrapRestoreResponseException(
        'Invalid bootstrap restore tables: ${error.message}',
        cause: error,
        stackTrace: stackTrace,
      );
    } on ArgumentError catch (error, stackTrace) {
      throw InvalidBootstrapRestoreResponseException(
        'Invalid bootstrap restore table values.',
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  static const typeName = 'BootstrapRestoreTables';
  static const appSettingsKey = 'app_settings';
  static const trackerCategoriesKey = 'tracker_categories';
  static const trackerItemsKey = 'tracker_items';
  static const dailyAmalLogsKey = 'daily_amal_logs';
  static const dhikrItemsKey = 'dhikr_items';
  static const dhikrLogsKey = 'dhikr_logs';
  static const readingItemsKey = 'reading_items';
  static const readingLogsKey = 'reading_logs';
  static const reflectionLogsKey = 'reflection_logs';
  static const duaUserStatesKey = 'dua_user_states';
  static const prayerLogsKey = 'prayer_logs';
  static const kazaTrackersKey = 'kaza_trackers';
  static const kazaLogsKey = 'kaza_logs';
  static const reminderCategoriesKey = 'reminder_categories';
  static const reminderRulesKey = 'reminder_rules';
  // Day planner, sent for schemaVersion 2 (migration 0060).
  static const lifeCategoriesKey = 'life_categories';
  static const planBlocksKey = 'plan_blocks';
  static const blockDayStatusesKey = 'block_day_statuses';
  // Goals and tasks, sent for schemaVersion 3 (migration 0062).
  static const goalsKey = 'goals';
  static const goalMilestonesKey = 'goal_milestones';
  static const planTasksKey = 'plan_tasks';
  // Weekly reviews, sent for schemaVersion 4 (migration 0063).
  static const weeklyReviewsKey = 'weekly_reviews';
  // Focus sessions, sent for schemaVersion 5 (migration 0064).
  static const focusSessionsKey = 'focus_sessions';

  final List<Map<String, dynamic>> appSettings;
  final List<Map<String, dynamic>> trackerCategories;
  final List<Map<String, dynamic>> trackerItems;
  final List<Map<String, dynamic>> dailyAmalLogs;
  final List<Map<String, dynamic>> dhikrItems;
  final List<Map<String, dynamic>> dhikrLogs;
  final List<Map<String, dynamic>> readingItems;
  final List<Map<String, dynamic>> readingLogs;
  final List<Map<String, dynamic>> reflectionLogs;
  final List<Map<String, dynamic>> duaUserStates;
  final List<Map<String, dynamic>> prayerLogs;
  final List<Map<String, dynamic>> kazaTrackers;
  final List<Map<String, dynamic>> kazaLogs;
  final List<Map<String, dynamic>> reminderCategories;
  final List<Map<String, dynamic>> reminderRules;
  final List<Map<String, dynamic>> lifeCategories;
  final List<Map<String, dynamic>> planBlocks;
  final List<Map<String, dynamic>> blockDayStatuses;
  final List<Map<String, dynamic>> goals;
  final List<Map<String, dynamic>> goalMilestones;
  final List<Map<String, dynamic>> planTasks;
  final List<Map<String, dynamic>> weeklyReviews;
  final List<Map<String, dynamic>> focusSessions;

  Map<String, dynamic> toJson() {
    return {
      appSettingsKey: appSettings,
      trackerCategoriesKey: trackerCategories,
      trackerItemsKey: trackerItems,
      dailyAmalLogsKey: dailyAmalLogs,
      dhikrItemsKey: dhikrItems,
      dhikrLogsKey: dhikrLogs,
      readingItemsKey: readingItems,
      readingLogsKey: readingLogs,
      reflectionLogsKey: reflectionLogs,
      duaUserStatesKey: duaUserStates,
      prayerLogsKey: prayerLogs,
      kazaTrackersKey: kazaTrackers,
      kazaLogsKey: kazaLogs,
      reminderCategoriesKey: reminderCategories,
      reminderRulesKey: reminderRules,
      if (lifeCategories.isNotEmpty) lifeCategoriesKey: lifeCategories,
      if (planBlocks.isNotEmpty) planBlocksKey: planBlocks,
      if (blockDayStatuses.isNotEmpty) blockDayStatusesKey: blockDayStatuses,
      if (goals.isNotEmpty) goalsKey: goals,
      if (goalMilestones.isNotEmpty) goalMilestonesKey: goalMilestones,
      if (planTasks.isNotEmpty) planTasksKey: planTasks,
      if (weeklyReviews.isNotEmpty) weeklyReviewsKey: weeklyReviews,
      if (focusSessions.isNotEmpty) focusSessionsKey: focusSessions,
    };
  }
}

final class InvalidBootstrapRestoreResponseException implements Exception {
  const InvalidBootstrapRestoreResponseException(
    this.message, {
    this.cause,
    this.stackTrace,
  });

  final String message;
  final Object? cause;
  final StackTrace? stackTrace;

  @override
  String toString() => '$runtimeType: $message';
}

void _expectKeys(
  Map<String, dynamic> json,
  Set<String> expectedKeys,
  String typeName,
) {
  final actualKeys = json.keys.toSet();
  if (actualKeys.length != expectedKeys.length ||
      !actualKeys.containsAll(expectedKeys)) {
    throw FormatException(
      '$typeName JSON keys must be exactly ${expectedKeys.join(', ')}.',
      json,
    );
  }
}

String _readString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('Expected "$key" to be a non-empty string.', value);
  }
  return value;
}

Map<String, dynamic> _readMap(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! Map<String, dynamic>) {
    throw FormatException('Expected "$key" to be a JSON object.', value);
  }
  return Map<String, dynamic>.unmodifiable(value);
}

List<Map<String, dynamic>> _readRowList(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! List) {
    throw FormatException('Expected "$key" to be a list.', value);
  }

  return [for (final row in value) _readRowObject(row, key)];
}

Map<String, dynamic> _readRowObject(Object? value, String tableKey) {
  if (value is! Map<String, dynamic>) {
    throw FormatException(
      'Expected every "$tableKey" row to be a JSON object.',
      value,
    );
  }
  return Map<String, dynamic>.unmodifiable(value);
}

List<Map<String, dynamic>> _immutableRows(List<Map<String, dynamic>> rows) {
  return List<Map<String, dynamic>>.unmodifiable(
    rows.map((row) => Map<String, dynamic>.unmodifiable(row)),
  );
}
