part of '../app_database.dart';

class TrackerCategories extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().clientDefault(() => const Uuid().v4())();
  TextColumn get userId => text().nullable()();
  TextColumn get section => text()();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  TextColumn get iconKey => text()();
  TextColumn get colorToken => text()();
  IntColumn get sortOrder => integer()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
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

class TrackerItems extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().clientDefault(() => const Uuid().v4())();
  TextColumn get userId => text().nullable()();
  TextColumn get section => text()();
  TextColumn get categoryId => text().references(TrackerCategories, #id)();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  TextColumn get trackerType => text()();
  RealColumn get targetValue => real().nullable()();
  RealColumn get sessionTarget => real().nullable()();
  TextColumn get unit => text().nullable()();
  TextColumn get iconKey => text()();
  TextColumn get colorToken => text()();
  IntColumn get sortOrder => integer()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  BoolColumn get reminderEnabled =>
      boolean().withDefault(const Constant(false))();
  TextColumn get routineSlot => text().nullable()();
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

class DailyAmalLogs extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().clientDefault(() => const Uuid().v4())();
  TextColumn get userId => text().nullable()();
  TextColumn get trackerItemId => text().references(TrackerItems, #id)();
  TextColumn get logDate => text().map(const CalendarDayConverter())();
  TextColumn get snapshotItemTitle => text().nullable()();
  TextColumn get snapshotItemDescription => text().nullable()();
  TextColumn get snapshotItemCategoryId => text().nullable()();
  TextColumn get snapshotItemCategoryName => text().nullable()();
  TextColumn get snapshotCategoryIconKey => text().nullable()();
  TextColumn get snapshotCategoryColorToken => text().nullable()();
  TextColumn get snapshotTrackerType => text().nullable()();
  RealColumn get snapshotTargetValue => real().nullable()();
  TextColumn get snapshotUnit => text().nullable()();
  TextColumn get snapshotItemIconKey => text().nullable()();
  TextColumn get snapshotItemColorToken => text().nullable()();
  RealColumn get completedValue => real().nullable()();
  RealColumn get targetValueSnapshot => real().nullable()();
  TextColumn get unitSnapshot => text().nullable()();
  TextColumn get trackerTypeSnapshot => text().nullable()();
  TextColumn get itemTitleSnapshot => text().nullable()();
  TextColumn get categoryNameSnapshot => text().nullable()();
  TextColumn get iconKeySnapshot => text().nullable()();
  TextColumn get colorTokenSnapshot => text().nullable()();
  DateTimeColumn get loggedAt => dateTime().nullable()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  TextColumn get note => text().nullable()();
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

  @override
  List<String> get customConstraints => ['UNIQUE(tracker_item_id, log_date)'];
}

class DhikrLogs extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().clientDefault(() => const Uuid().v4())();
  TextColumn get userId => text().nullable()();
  TextColumn get trackerItemId => text().references(TrackerItems, #id)();
  TextColumn get logDate => text().map(const CalendarDayConverter())();
  TextColumn get snapshotItemTitle => text().nullable()();
  TextColumn get snapshotItemDescription => text().nullable()();
  TextColumn get snapshotItemCategoryId => text().nullable()();
  TextColumn get snapshotItemCategoryName => text().nullable()();
  TextColumn get snapshotCategoryIconKey => text().nullable()();
  TextColumn get snapshotCategoryColorToken => text().nullable()();
  TextColumn get snapshotTrackerType => text().nullable()();
  RealColumn get snapshotTargetValue => real().nullable()();
  TextColumn get snapshotUnit => text().nullable()();
  TextColumn get snapshotItemIconKey => text().nullable()();
  TextColumn get snapshotItemColorToken => text().nullable()();
  TextColumn get itemTitleSnapshot => text().nullable()();
  TextColumn get categoryNameSnapshot => text().nullable()();
  TextColumn get iconKeySnapshot => text().nullable()();
  TextColumn get colorTokenSnapshot => text().nullable()();
  TextColumn get unitSnapshot => text().nullable()();
  TextColumn get trackerTypeSnapshot => text().nullable()();
  DateTimeColumn get loggedAt => dateTime().nullable()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  IntColumn get targetCount => integer().nullable()();
  IntColumn get completedCount => integer().withDefault(const Constant(0))();
  IntColumn get sessionCount => integer().withDefault(const Constant(0))();
  TextColumn get sessionCountsJson => text().nullable()();
  TextColumn get note => text().nullable()();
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

  @override
  List<String> get customConstraints => ['UNIQUE(tracker_item_id, log_date)'];
}

class ReadingLogs extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().clientDefault(() => const Uuid().v4())();
  TextColumn get userId => text().nullable()();
  TextColumn get trackerItemId => text().references(TrackerItems, #id)();
  TextColumn get logDate => text().map(const CalendarDayConverter())();
  TextColumn get snapshotItemTitle => text().nullable()();
  TextColumn get snapshotItemDescription => text().nullable()();
  TextColumn get snapshotItemCategoryId => text().nullable()();
  TextColumn get snapshotItemCategoryName => text().nullable()();
  TextColumn get snapshotCategoryIconKey => text().nullable()();
  TextColumn get snapshotCategoryColorToken => text().nullable()();
  TextColumn get snapshotTrackerType => text().nullable()();
  RealColumn get snapshotTargetValue => real().nullable()();
  TextColumn get snapshotUnit => text().nullable()();
  TextColumn get snapshotItemIconKey => text().nullable()();
  TextColumn get snapshotItemColorToken => text().nullable()();
  TextColumn get itemTitleSnapshot => text().nullable()();
  TextColumn get categoryNameSnapshot => text().nullable()();
  TextColumn get iconKeySnapshot => text().nullable()();
  TextColumn get colorTokenSnapshot => text().nullable()();
  RealColumn get targetValueSnapshot => real().nullable()();
  TextColumn get unitSnapshot => text().nullable()();
  TextColumn get trackerTypeSnapshot => text().nullable()();
  DateTimeColumn get loggedAt => dateTime().nullable()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  TextColumn get readingType =>
      text().withDefault(Constant(ReadingType.custom.value))();
  RealColumn get targetValue => real().nullable()();
  RealColumn get completedValue => real().withDefault(const Constant(0))();
  TextColumn get unit =>
      text().withDefault(Constant(ReadingUnit.custom.value))();
  TextColumn get sourceName => text().nullable()();
  TextColumn get startReference => text().nullable()();
  TextColumn get endReference => text().nullable()();
  IntColumn get durationMinutes => integer().nullable()();
  TextColumn get sessionValuesJson => text().nullable()();
  TextColumn get note => text().nullable()();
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

  @override
  List<String> get customConstraints => ['UNIQUE(tracker_item_id, log_date)'];
}

class GunahLogs extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().clientDefault(() => const Uuid().v4())();
  TextColumn get userId => text().nullable()();
  TextColumn get trackerItemId => text().references(TrackerItems, #id)();
  TextColumn get logDate => text().map(const CalendarDayConverter())();
  TextColumn get snapshotItemTitle => text().nullable()();
  TextColumn get snapshotItemDescription => text().nullable()();
  TextColumn get snapshotItemCategoryId => text().nullable()();
  TextColumn get snapshotItemCategoryName => text().nullable()();
  TextColumn get snapshotCategoryIconKey => text().nullable()();
  TextColumn get snapshotCategoryColorToken => text().nullable()();
  TextColumn get snapshotTrackerType => text().nullable()();
  RealColumn get snapshotTargetValue => real().nullable()();
  TextColumn get snapshotUnit => text().nullable()();
  TextColumn get snapshotItemIconKey => text().nullable()();
  TextColumn get snapshotItemColorToken => text().nullable()();
  TextColumn get itemTitleSnapshot => text().nullable()();
  TextColumn get categoryNameSnapshot => text().nullable()();
  TextColumn get iconKeySnapshot => text().nullable()();
  TextColumn get colorTokenSnapshot => text().nullable()();
  TextColumn get trackerTypeSnapshot => text().nullable()();
  DateTimeColumn get loggedAt => dateTime().nullable()();
  DateTimeColumn get completedAt => dateTime().nullable()();
  TextColumn get status =>
      text().withDefault(Constant(GunahStatus.notMarked.value))();
  IntColumn get resistanceCount => integer().nullable()();
  TextColumn get note => text().nullable()();

  TextColumn get reflectionType =>
      text().withDefault(const Constant('daily_reflection'))();
  TextColumn get mood => text().nullable()();
  TextColumn get shortNote => text().nullable()();
  TextColumn get tomorrowIntention => text().nullable()();

  TextColumn get mistakeType => text().nullable()();
  TextColumn get mistakeText => text().nullable()();
  TextColumn get correctionActionType => text().nullable()();
  TextColumn get correctionActionText => text().nullable()();
  TextColumn get correctionStatus => text().nullable()();
  IntColumn get correctionTarget => integer().nullable()();
  IntColumn get correctionCompletedCount => integer().nullable()();
  DateTimeColumn get correctionCompletedAt => dateTime().nullable()();
  TextColumn get triggerReason => text().nullable()();
  TextColumn get preventionPlan => text().nullable()();
  TextColumn get extraPrivateNote => text().nullable()();

  BoolColumn get isPrivate => boolean().withDefault(const Constant(true))();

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

  // One daily reflection per item, day and type, but any number of
  // self-corrections: enforced by the partial unique index
  // `uq_gunah_logs_item_day_type` (AppDatabase), which a table constraint
  // cannot express.
}
