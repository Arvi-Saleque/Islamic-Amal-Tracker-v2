enum SyncStatus {
  localOnly('local_only'),
  pendingCreate('pending_create'),
  pendingUpdate('pending_update'),
  pendingDelete('pending_delete'),
  pending('pending'),
  syncing('syncing'),
  synced('synced'),
  failed('failed'),
  conflict('conflict');

  const SyncStatus(this.value);

  final String value;
}

class SyncOperationTypes {
  static const upsert = 'upsert';
  static const delete = 'delete';

  static const allowed = {upsert, delete};
}

class SyncOutboxStatuses {
  static const pending = 'pending';
  static const syncing = 'syncing';
  static const synced = 'synced';
  static const failed = 'failed';
  static const conflict = 'conflict';

  static const allowed = {pending, syncing, synced, failed, conflict};
}

class SyncRecordStatuses {
  static const localOnly = 'local_only';
  static const pending = 'pending';
  static const synced = 'synced';
  static const failed = 'failed';
  static const conflict = 'conflict';

  static const allowed = {localOnly, pending, synced, failed, conflict};
}

class SyncMetadataKeys {
  static const deviceId = 'device_id';
  static const currentUserId = 'current_user_id';
  static const lastPullCursor = 'last_pull_cursor';
  static const lastPullAt = 'last_pull_at';
  static const lastPullSuccessAt = 'last_pull_success_at';
  static const lastFullRestoreAt = 'last_full_restore_at';
  static const bootstrapRestorePending = 'bootstrap_restore_pending';
  static const lastBootstrapRestoreError = 'last_bootstrap_restore_error';
  static const lastBootstrapRestoreState = 'last_bootstrap_restore_state';
  static const lastBootstrapRestoreStatus = 'last_bootstrap_restore_status';
  static const lastBootstrapAppSettingsCount =
      'last_bootstrap_app_settings_count';
  static const lastBootstrapTrackerCategoriesCount =
      'last_bootstrap_tracker_categories_count';
  static const lastBootstrapTrackerItemsCount =
      'last_bootstrap_tracker_items_count';
  static const lastPushAt = 'last_push_at';
  static const lastPushSuccessAt = 'last_push_success_at';
  static const lastSyncSuccessAt = 'last_sync_success_at';
  static const schemaVersion = 'schema_version';
  static const lastPushBatchCount = 'last_push_batch_count';
  static const lastPushedOperationsCount = 'last_pushed_operations_count';
  static const lastPullPageCount = 'last_pull_page_count';
  static const lastBootstrapRestoredTable = 'last_bootstrap_restored_table';
  static const lastBootstrapRestoredRowCount =
      'last_bootstrap_restored_row_count';
  static const lastSyncDurationMs = 'last_sync_duration_ms';
  static const lastStaleSyncingRecoveredCount =
      'last_stale_syncing_recovered_count';
  static const lastAutoSyncStartedAt = 'last_auto_sync_started_at';
  static const lastAutoSyncFinishedAt = 'last_auto_sync_finished_at';
  static const lastAutoSyncStatus = 'last_auto_sync_status';
  static const lastAutoSyncError = 'last_auto_sync_error';
  static const lastAutoPushStatus = 'last_auto_push_status';
  static const lastAutoPushAcceptedCount = 'last_auto_push_accepted_count';
  static const lastAutoPushRejectedCount = 'last_auto_push_rejected_count';
  static const lastAutoPushConflictCount = 'last_auto_push_conflict_count';
  static const lastAutoPushError = 'last_auto_push_error';
  static const lastAutoPullStatus = 'last_auto_pull_status';
  static const lastAutoPullChangeCount = 'last_auto_pull_change_count';
  static const lastAutoPullError = 'last_auto_pull_error';
  static const lastPushError = 'last_push_error';
  static const lastPullError = 'last_pull_error';

  /// Set while a reminder rebuild after a pull has not succeeded yet. The
  /// pull cursor has already moved on, so the rebuild is retried after the
  /// next pull run instead of waiting for another reminder change.
  static const postPullReminderRebuildPending =
      'post_pull_reminder_rebuild_pending';

  /// Set when guest data was adopted into an account. Pushing waits until
  /// one full pull has run, so the account's own default categories and core
  /// reminders arrive first and the guest's copies can be merged into them
  /// instead of being uploaded as duplicates.
  static const pullBeforePushPending = 'pull_before_push_pending';

  static const bootstrapAuditPagesFetched = 'bootstrap_audit_pages_fetched';
  static const bootstrapAuditRowsFetchedJson =
      'bootstrap_audit_rows_fetched_json';
  static const bootstrapAuditRowsAppliedJson =
      'bootstrap_audit_rows_applied_json';
  static const bootstrapAuditRowsFailedJson =
      'bootstrap_audit_rows_failed_json';
}

enum PrayerName {
  fajr('fajr'),
  dhuhr('dhuhr'),
  asr('asr'),
  maghrib('maghrib'),
  isha('isha');

  const PrayerName(this.value);

  final String value;
}

enum FardStatus {
  notMarked('not_marked'),
  prayed('prayed'),
  kaza('kaza'),
  missed('missed'),
  excused('excused');

  const FardStatus(this.value);

  final String value;
}

enum PunctualityStatus {
  onTime('on_time'),
  lateWithinTime('late_within_time'),
  notApplicable('not_applicable');

  const PunctualityStatus(this.value);

  final String value;
}

enum JamaatStatus {
  /// In congregation; with the jamaat split on: from the first takbir, or no
  /// rakat missed (takbir-e-ula).
  congregation('congregation'),

  /// In congregation, at least one rakat missed (masbuq). Only with the
  /// jamaat split on (gender plan step 2, 2026-11-17).
  congregationMasbuq('congregation_masbuq'),
  alone('alone'),
  notApplicable('not_applicable');

  const JamaatStatus(this.value);

  final String value;
}

enum SunnahStatus {
  notMarked('not_marked'),
  prayed('prayed'),
  missed('missed'),
  notApplicable('not_applicable');

  const SunnahStatus(this.value);

  final String value;
}

enum WitrStatus {
  notMarked('not_marked'),
  prayed('prayed'),
  missed('missed'),
  notApplicable('not_applicable');

  const WitrStatus(this.value);

  final String value;
}

enum JumuahStatus {
  notMarked('not_marked'),
  prayedJumuah('prayed_jumuah'),
  prayedDhuhrInstead('prayed_dhuhr_instead'),
  missed('missed'),
  excused('excused');

  const JumuahStatus(this.value);

  final String value;
}

enum TrackerSection {
  dailyAmal('daily_amal'),
  dhikr('dhikr'),
  reading('reading'),
  gunah('gunah'),

  /// Everyday habits (walk, exercise, meals) that live only in the routine
  /// (2026-11-18): no page of their own, not part of the amal stats or the
  /// amal list. Ticked like an amal (daily_amal_logs). Their category is
  /// the hidden one (`routineHabitCategoryIconKey`).
  habit('habit');

  const TrackerSection(this.value);

  final String value;
}

enum TrackerType {
  boolean('boolean'),
  counter('counter'),
  readingProgress('reading_progress'),
  reflection('reflection');

  const TrackerType(this.value);

  final String value;
}

enum ReadingType {
  quran('quran'),
  hadith('hadith'),
  tafsir('tafsir'),
  seerah('seerah'),
  islamicBook('islamic_book'),
  custom('custom');

  const ReadingType(this.value);

  final String value;
}

enum ReadingUnit {
  pages('pages'),
  minutes('minutes'),
  ayah('ayah'),
  surah('surah'),
  juz('juz'),
  chapters('chapters'),
  hadithCount('hadith_count'),
  custom('custom');

  const ReadingUnit(this.value);

  final String value;
}

enum GunahStatus {
  notMarked('not_marked'),
  cleanDay('clean_day'),
  resisted('resisted'),
  struggled('struggled'),
  repented('repented'),
  needsReflection('needs_reflection');

  const GunahStatus(this.value);

  final String value;
}

enum ReminderTargetType {
  trackerItem('tracker_item'),
  duaEntry('dua_entry'),
  prayer('prayer'),
  custom('custom');

  const ReminderTargetType(this.value);

  final String value;
}

enum ReminderScheduleType {
  fixedTime('fixed_time'),
  beforePrayer('before_prayer'), // deprecated, keeping for compat
  afterPrayer('after_prayer'), // deprecated, keeping for compat
  beforePrayerStart('before_prayer_start'),
  afterPrayerStart('after_prayer_start'),
  beforePrayerEnd('before_prayer_end'),
  beforeJamaah('before_jamaah'),
  afterJamaah('after_jamaah');

  const ReminderScheduleType(this.value);

  final String value;
}

enum DeliveryMode {
  silentNotification('silent_notification'),
  gentleBeep('gentle_beep'),
  silentFullScreen('silent_full_screen'),
  gentleFullScreen('gentle_full_screen'),
  strongAlarm('strong_alarm');

  const DeliveryMode(this.value);

  final String value;
}

extension DeliveryModeCapabilities on DeliveryMode {
  /// Shown natively over the lock screen (FullScreenReminderActivity).
  bool get isFullScreen =>
      this == DeliveryMode.silentFullScreen ||
      this == DeliveryMode.gentleFullScreen;

  bool get isStrong => this == DeliveryMode.strongAlarm;

  bool get isSilent =>
      this == DeliveryMode.silentNotification ||
      this == DeliveryMode.silentFullScreen;

  bool get usesAlarmClock => isStrong;
  bool get supportsMission => isStrong;
  bool get supportsStrongSnooze => isStrong;

  bool get usesShortNotificationSound =>
      this == DeliveryMode.gentleBeep || this == DeliveryMode.gentleFullScreen;
}

/// Parses a stored delivery mode. Unknown values fall back to gentle.
DeliveryMode deliveryModeFromValue(String? value) {
  return DeliveryMode.values.firstWhere(
    (mode) => mode.value == value,
    orElse: () => DeliveryMode.gentleBeep,
  );
}

bool isFullScreenDeliveryModeValue(String? value) =>
    value == DeliveryMode.silentFullScreen.value ||
    value == DeliveryMode.gentleFullScreen.value;

enum SnoozePolicy {
  disabled('disabled'),
  fiveMinutes('five_minutes'),
  tenMinutes('ten_minutes');

  const SnoozePolicy(this.value);

  final String value;
}

enum ReminderTone {
  defaultTone('default'),
  beep('beep'),
  azan('azan');

  const ReminderTone(this.value);

  final String value;
}

enum RoutineSlot {
  tahajjud('tahajjud'),
  afterFajr('after_fajr'),
  // Needs supabase/migrations 0069 on the server (routine_slot and
  // builtin_key checks) before a release.
  duha('duha'),
  afterDhuhr('after_dhuhr'),
  afterAsr('after_asr'),
  afterMaghrib('after_maghrib'),
  afterIsha('after_isha'),
  beforeSleep('before_sleep'),
  friday('friday');

  const RoutineSlot(this.value);

  final String value;

  static RoutineSlot? fromValue(String? value) {
    if (value == null) return null;
    for (final slot in RoutineSlot.values) {
      if (slot.value == value) return slot;
    }
    return null;
  }

  /// Every slot in a stored value such as `after_fajr,after_isha`, in the
  /// stored order, without duplicates or unknown values.
  static List<RoutineSlot> listFromValue(String? value) {
    if (value == null || value.isEmpty) return const [];
    final slots = <RoutineSlot>[];
    for (final part in value.split(',')) {
      final slot = fromValue(part.trim());
      if (slot != null && !slots.contains(slot)) slots.add(slot);
    }
    return slots;
  }

  /// The first slot of a stored value; what a single-slot picker shows.
  static RoutineSlot? firstFromValue(String? value) {
    final slots = listFromValue(value);
    return slots.isEmpty ? null : slots.first;
  }

  /// The slots after a single-slot picker moved [from] (the slot it showed)
  /// to [to]. Other slots the item is in are kept. [to] == null means
  /// "not in any routine".
  static List<RoutineSlot> replaceInList(
    List<RoutineSlot> current, {
    required RoutineSlot? from,
    required RoutineSlot? to,
  }) {
    if (to == null) return const [];
    if (from == to) return List.of(current);
    final next = <RoutineSlot>[];
    var placed = false;
    for (final slot in current) {
      if (slot == from) {
        if (!current.contains(to)) {
          next.add(to);
          placed = true;
        }
        continue;
      }
      if (slot == to) placed = true;
      next.add(slot);
    }
    if (!placed) next.add(to);
    return next;
  }
}

enum ReflectionMode {
  selfControl('self_control'),
  habitResistance('habit_resistance'),
  repentance('repentance'),
  gratitude('gratitude'),
  dailyReview('daily_review'),
  custom('custom');

  const ReflectionMode(this.value);

  final String value;

  static ReflectionMode fromValue(String? value) {
    if (value == null) return ReflectionMode.selfControl;
    for (final mode in ReflectionMode.values) {
      if (mode.value == value) return mode;
    }
    return ReflectionMode.selfControl;
  }
}

enum ReflectionType {
  dailyReflection('daily_reflection'),
  selfCorrection('self_correction');

  const ReflectionType(this.value);

  final String value;

  static ReflectionType fromValue(String? value) {
    if (value == null) return ReflectionType.dailyReflection;
    for (final type in ReflectionType.values) {
      if (type.value == value) return type;
    }
    return ReflectionType.dailyReflection;
  }
}

enum CorrectionStatus {
  planned('planned'),
  done('done'),
  skipped('skipped');

  const CorrectionStatus(this.value);

  final String value;

  static CorrectionStatus fromValue(String? value) {
    if (value == null) return CorrectionStatus.planned;
    for (final status in CorrectionStatus.values) {
      if (status.value == value) return status;
    }
    return CorrectionStatus.planned;
  }
}

enum MistakeType {
  anger('anger'),
  backbiting('backbiting'),
  lie('lie'),
  wastedTime('wasted_time'),
  missedPrayer('missed_prayer'),
  delayedPrayer('delayed_prayer'),
  badHabit('bad_habit'),
  disrespect('disrespect'),
  jealousy('jealousy'),
  custom('custom');

  const MistakeType(this.value);

  final String value;

  static MistakeType fromValue(String? value) {
    if (value == null) return MistakeType.custom;
    for (final type in MistakeType.values) {
      if (type.value == value) return type;
    }
    return MistakeType.custom;
  }
}

enum CorrectionActionType {
  istighfar('istighfar'),
  naflSalah('nafl_salah'),
  charity('charity'),
  quran('quran'),
  dhikr('dhikr'),
  apology('apology'),
  helpSomeone('help_someone'),
  fasting('fasting'),
  custom('custom');

  const CorrectionActionType(this.value);

  final String value;

  static CorrectionActionType fromValue(String? value) {
    if (value == null) return CorrectionActionType.custom;
    for (final type in CorrectionActionType.values) {
      if (type.value == value) return type;
    }
    return CorrectionActionType.custom;
  }
}
