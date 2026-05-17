part of '../app_database.dart';

class ReminderRules extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().nullable()();
  TextColumn get userId => text().nullable()();
  TextColumn get targetType => text()();
  TextColumn get targetId => text()();
  TextColumn get title => text()();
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
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['UNIQUE(target_type, target_id)'];
}
