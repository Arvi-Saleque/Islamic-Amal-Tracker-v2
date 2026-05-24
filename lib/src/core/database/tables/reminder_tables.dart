part of '../app_database.dart';

class ReminderRules extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().nullable()();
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
      text().withDefault(Constant(ReminderTone.gentle.value))();
  BoolColumn get isEnabled => boolean().withDefault(const Constant(true))();
  TextColumn get syncStatus =>
      text().withDefault(Constant(SyncStatus.localOnly.value))();
  TextColumn get note => text().nullable()();
  TextColumn get categoryId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['UNIQUE(target_type, target_id)'];
}

class ReminderCategories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get iconKey => text().nullable()();
  TextColumn get colorToken => text().nullable()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
