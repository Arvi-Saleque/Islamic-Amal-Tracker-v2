part of '../app_database.dart';

class ReminderRules extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().clientDefault(() => const Uuid().v4())();
  TextColumn get userId => text().nullable()();
  TextColumn get targetType => text()();
  TextColumn get targetId => text()();
  TextColumn get title => text()();

  // --- New fields for Smart Reminders ---
  TextColumn get titleKey => text().nullable()();
  TextColumn get descriptionKey => text().nullable()();
  BoolColumn get isCore => boolean().withDefault(const Constant(false))();
  BoolColumn get canDisable => boolean().withDefault(const Constant(true))();
  TextColumn get deliveryMode =>
      text().withDefault(Constant(DeliveryMode.gentleBeep.value))();
  TextColumn get prayerName => text().nullable()();
  IntColumn get fixedTimeMinutes => integer().nullable()();
  IntColumn get offsetMinutes => integer().nullable()();
  TextColumn get repeatDays => text().nullable()();
  TextColumn get snoozePolicy =>
      text().withDefault(Constant(SnoozePolicy.disabled.value))();
  BoolColumn get vibrationEnabled =>
      boolean().withDefault(const Constant(true))();
  TextColumn get soundKey => text().nullable()();
  TextColumn get missionType => text().nullable()();
  IntColumn get missionTarget => integer().nullable()();
  TextColumn get missionDhikrText => text().nullable()();

  // --- Existing fields (preserved) ---
  TextColumn get scheduleType =>
      text().withDefault(Constant(ReminderScheduleType.fixedTime.value))();
  IntColumn get hour => integer().nullable()();
  IntColumn get minute => integer().nullable()();
  TextColumn get daysOfWeek => text().nullable()();
  TextColumn get anchorPrayer =>
      text().nullable()(); // 'fajr' | 'dhuhr' | 'asr' | 'maghrib' | 'isha'
  IntColumn get anchorOffset => integer()
      .nullable()(); // minutes offset from prayer (positive = after, negative = before)
  TextColumn get tone =>
      text().withDefault(Constant(ReminderTone.defaultTone.value))();
  BoolColumn get isEnabled => boolean().withDefault(const Constant(true))();
  TextColumn get syncStatus =>
      text().clientDefault(() => SyncStatus.pending.value)();
  TextColumn get note => text().nullable()();
  TextColumn get categoryId => text().nullable()();
  DateTimeColumn get createdAt =>
      dateTime().clientDefault(() => DateTime.now().toUtc())();
  DateTimeColumn get updatedAt =>
      dateTime().clientDefault(() => DateTime.now().toUtc())();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();
  TextColumn get sourceDeviceId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class ReminderCategories extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().clientDefault(() => const Uuid().v4())();
  TextColumn get userId => text().nullable()();
  TextColumn get name => text()();
  TextColumn get iconKey => text().nullable()();
  TextColumn get colorToken => text().nullable()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  TextColumn get syncStatus =>
      text().clientDefault(() => SyncStatus.pending.value)();
  DateTimeColumn get createdAt =>
      dateTime().clientDefault(() => DateTime.now().toUtc())();
  DateTimeColumn get updatedAt =>
      dateTime().clientDefault(() => DateTime.now().toUtc())();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  IntColumn get version => integer().withDefault(const Constant(1))();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();
  TextColumn get sourceDeviceId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
