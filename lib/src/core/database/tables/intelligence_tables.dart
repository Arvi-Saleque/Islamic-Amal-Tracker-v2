part of '../app_database.dart';

class TrackerActionEvents extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().clientDefault(() => const Uuid().v4())();
  TextColumn get userId => text().nullable()();
  TextColumn get itemType => text()();
  TextColumn get itemId => text().nullable()();
  TextColumn get actionType => text()();
  DateTimeColumn get actionAt => dateTime()();
  DateTimeColumn get actionDate => dateTime()();
  TextColumn get relatedPrayer => text().nullable()();
  TextColumn get routineSlot => text().nullable()();
  TextColumn get source => text().nullable()();
  RealColumn get valueDelta => real().nullable()();
  RealColumn get valueBefore => real().nullable()();
  RealColumn get valueAfter => real().nullable()();
  TextColumn get metadataJson => text().nullable()();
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

class HomeRecommendationEvents extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().clientDefault(() => const Uuid().v4())();
  TextColumn get userId => text().nullable()();
  DateTimeColumn get shownAt => dateTime()();
  DateTimeColumn get shownDate => dateTime()();
  TextColumn get recommendationType => text()();
  TextColumn get targetType => text().nullable()();
  TextColumn get targetId => text().nullable()();
  TextColumn get targetTitleSnapshot => text().nullable()();
  TextColumn get reasonCode => text()();
  RealColumn get score => real().nullable()();
  IntColumn get priorityRank => integer().nullable()();
  DateTimeColumn get tappedAt => dateTime().nullable()();
  DateTimeColumn get dismissedAt => dateTime().nullable()();
  DateTimeColumn get completedAfterAt => dateTime().nullable()();
  IntColumn get completedWithinMinutes => integer().nullable()();
  TextColumn get destination => text().nullable()();
  TextColumn get sourceVersion => text().nullable()();
  TextColumn get metadataJson => text().nullable()();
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

class HabitInsightCache extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().clientDefault(() => const Uuid().v4())();
  TextColumn get userId => text().nullable()();
  TextColumn get insightType => text()();
  TextColumn get targetType => text().nullable()();
  TextColumn get targetId => text().nullable()();
  TextColumn get targetTitleSnapshot => text().nullable()();
  DateTimeColumn get calculatedForDate => dateTime()();
  TextColumn get window => text()();
  TextColumn get relatedPrayer => text().nullable()();
  TextColumn get routineSlot => text().nullable()();
  RealColumn get confidence => real().nullable()();
  RealColumn get score => real().nullable()();
  IntColumn get countValue => integer().nullable()();
  RealColumn get rateValue => real().nullable()();
  DateTimeColumn get lastOccurredAt => dateTime().nullable()();
  TextColumn get metadataJson => text().nullable()();
  DateTimeColumn get expiresAt => dateTime().nullable()();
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

class SmartReminderEvents extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().clientDefault(() => const Uuid().v4())();
  TextColumn get userId => text().nullable()();
  TextColumn get reminderRuleId =>
      text().nullable().references(ReminderRules, #id)();
  TextColumn get targetType => text()();
  TextColumn get targetId => text().nullable()();
  TextColumn get reminderType => text()();
  DateTimeColumn get scheduledFor => dateTime()();
  DateTimeColumn get firedAt => dateTime().nullable()();
  DateTimeColumn get openedAt => dateTime().nullable()();
  DateTimeColumn get snoozedAt => dateTime().nullable()();
  DateTimeColumn get dismissedAt => dateTime().nullable()();
  DateTimeColumn get completedAfterAt => dateTime().nullable()();
  IntColumn get completedWithinMinutes => integer().nullable()();
  TextColumn get actionTaken => text().nullable()();
  TextColumn get relatedPrayer => text().nullable()();
  TextColumn get routineSlot => text().nullable()();
  RealColumn get effectivenessScore => real().nullable()();
  TextColumn get sourceVersion => text().nullable()();
  TextColumn get metadataJson => text().nullable()();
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
