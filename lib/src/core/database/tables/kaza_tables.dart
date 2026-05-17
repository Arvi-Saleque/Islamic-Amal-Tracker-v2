part of '../app_database.dart';

class KazaTrackers extends Table {
  TextColumn get id => text()();
  TextColumn get prayerName => text()();
  IntColumn get pendingCount => integer().withDefault(const Constant(0))();
  IntColumn get completedCount => integer().withDefault(const Constant(0))();
  IntColumn get dailyTarget => integer().nullable()();
  TextColumn get syncStatus =>
      text().withDefault(Constant(SyncStatus.localOnly.value))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['UNIQUE(prayer_name)'];
}

class KazaLogs extends Table {
  TextColumn get id => text()();
  TextColumn get prayerName => text()();
  DateTimeColumn get logDate => dateTime()();
  IntColumn get count => integer().withDefault(const Constant(0))();
  DateTimeColumn get loggedAt => dateTime().nullable()();
  TextColumn get note => text().nullable()();
  TextColumn get syncStatus =>
      text().withDefault(Constant(SyncStatus.localOnly.value))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['UNIQUE(prayer_name, log_date)'];
}
