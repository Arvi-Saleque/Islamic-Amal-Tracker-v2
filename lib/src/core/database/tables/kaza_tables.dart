part of '../app_database.dart';

class KazaTrackers extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().clientDefault(() => const Uuid().v4())();
  TextColumn get userId => text().nullable()();
  TextColumn get prayerName => text()();
  IntColumn get pendingCount => integer().withDefault(const Constant(0))();
  IntColumn get completedCount => integer().withDefault(const Constant(0))();
  IntColumn get dailyTarget => integer().nullable()();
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
  List<String> get customConstraints => ['UNIQUE(prayer_name)'];
}

class KazaLogs extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().clientDefault(() => const Uuid().v4())();
  TextColumn get userId => text().nullable()();
  TextColumn get prayerName => text()();
  TextColumn get logDate => text().map(const CalendarDayConverter())();
  IntColumn get count => integer().withDefault(const Constant(0))();
  DateTimeColumn get loggedAt => dateTime().nullable()();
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
  List<String> get customConstraints => ['UNIQUE(prayer_name, log_date)'];
}
