enum SyncOperationType {
  upsert('upsert'),
  delete('delete');

  const SyncOperationType(this.wireName);

  final String wireName;

  static SyncOperationType fromWireName(String wireName) {
    return switch (wireName) {
      'upsert' => SyncOperationType.upsert,
      'delete' => SyncOperationType.delete,
      _ => throw ArgumentError.value(
        wireName,
        'wireName',
        'Unknown sync operation type wire name.',
      ),
    };
  }
}

enum SyncOperationStatus {
  pending('pending'),
  syncing('syncing'),
  synced('synced'),
  failed('failed'),
  conflict('conflict');

  const SyncOperationStatus(this.wireName);

  final String wireName;

  static SyncOperationStatus fromWireName(String wireName) {
    return switch (wireName) {
      'pending' => SyncOperationStatus.pending,
      'syncing' => SyncOperationStatus.syncing,
      'synced' => SyncOperationStatus.synced,
      'failed' => SyncOperationStatus.failed,
      'conflict' => SyncOperationStatus.conflict,
      _ => throw ArgumentError.value(
        wireName,
        'wireName',
        'Unknown sync operation status wire name.',
      ),
    };
  }
}

enum SyncRecordStatus {
  localOnly('local_only'),
  pending('pending'),
  synced('synced'),
  failed('failed'),
  conflict('conflict'),
  deleted('deleted');

  const SyncRecordStatus(this.wireName);

  final String wireName;

  static SyncRecordStatus fromWireName(String wireName) {
    return switch (wireName) {
      'local_only' => SyncRecordStatus.localOnly,
      'pending' => SyncRecordStatus.pending,
      'synced' => SyncRecordStatus.synced,
      'failed' => SyncRecordStatus.failed,
      'conflict' => SyncRecordStatus.conflict,
      'deleted' => SyncRecordStatus.deleted,
      _ => throw ArgumentError.value(
        wireName,
        'wireName',
        'Unknown sync record status wire name.',
      ),
    };
  }
}

enum SyncDirection {
  push('push'),
  pull('pull'),
  bootstrapRestore('bootstrap_restore');

  const SyncDirection(this.wireName);

  final String wireName;

  static SyncDirection fromWireName(String wireName) {
    return switch (wireName) {
      'push' => SyncDirection.push,
      'pull' => SyncDirection.pull,
      'bootstrap_restore' => SyncDirection.bootstrapRestore,
      _ => throw ArgumentError.value(
        wireName,
        'wireName',
        'Unknown sync direction wire name.',
      ),
    };
  }
}

enum SyncableTable {
  appSettings('app_settings'),
  prayerLogs('prayer_logs'),
  trackerCategories('tracker_categories'),
  trackerItems('tracker_items'),
  dailyAmalLogs('daily_amal_logs'),
  dhikrItems('dhikr_items'),
  dhikrLogs('dhikr_logs'),
  readingItems('reading_items'),
  readingLogs('reading_logs'),
  reflectionLogs('reflection_logs'),
  kazaTrackers('kaza_trackers'),
  kazaLogs('kaza_logs'),
  reminderCategories('reminder_categories'),
  reminderRules('reminder_rules'),
  duaUserStates('dua_user_states'),
  lifeCategories('life_categories'),
  planBlocks('plan_blocks'),
  blockDayStatuses('block_day_statuses'),
  goals('goals'),
  goalMilestones('goal_milestones'),
  planTasks('plan_tasks'),
  weeklyReviews('weekly_reviews'),
  focusSessions('focus_sessions'),
  prayerTimeCache('prayer_time_cache');

  const SyncableTable(this.wireName);

  final String wireName;

  static SyncableTable fromWireName(String wireName) {
    return switch (wireName) {
      'app_settings' => SyncableTable.appSettings,
      'prayer_logs' => SyncableTable.prayerLogs,
      'tracker_categories' => SyncableTable.trackerCategories,
      'tracker_items' => SyncableTable.trackerItems,
      'daily_amal_logs' => SyncableTable.dailyAmalLogs,
      'dhikr_items' => SyncableTable.dhikrItems,
      'dhikr_logs' => SyncableTable.dhikrLogs,
      'reading_items' => SyncableTable.readingItems,
      'reading_logs' => SyncableTable.readingLogs,
      'reflection_logs' => SyncableTable.reflectionLogs,
      'kaza_trackers' => SyncableTable.kazaTrackers,
      'kaza_logs' => SyncableTable.kazaLogs,
      'reminder_categories' => SyncableTable.reminderCategories,
      'reminder_rules' => SyncableTable.reminderRules,
      'dua_user_states' => SyncableTable.duaUserStates,
      'life_categories' => SyncableTable.lifeCategories,
      'plan_blocks' => SyncableTable.planBlocks,
      'block_day_statuses' => SyncableTable.blockDayStatuses,
      'goals' => SyncableTable.goals,
      'goal_milestones' => SyncableTable.goalMilestones,
      'plan_tasks' => SyncableTable.planTasks,
      'weekly_reviews' => SyncableTable.weeklyReviews,
      'focus_sessions' => SyncableTable.focusSessions,
      'prayer_time_cache' => SyncableTable.prayerTimeCache,
      _ => throw ArgumentError.value(
        wireName,
        'wireName',
        'Unknown syncable table wire name.',
      ),
    };
  }
}

class SyncConflictResolutionStatus {
  static const String pending = 'pending';
  static const String autoResolved = 'auto_resolved';
  static const String manualRequired = 'manual_required';
  static const String failedResolution = 'failed_resolution';
}
