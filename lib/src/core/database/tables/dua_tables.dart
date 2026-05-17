part of '../app_database.dart';

class DuaCategories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  TextColumn get iconKey => text()();
  TextColumn get colorToken => text()();
  IntColumn get sortOrder => integer()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class DuaEntries extends Table {
  TextColumn get id => text()();
  TextColumn get categoryId => text().references(DuaCategories, #id)();
  TextColumn get title => text()();
  TextColumn get arabicText => text()();
  TextColumn get transliteration => text().nullable()();
  TextColumn get englishMeaning => text()();
  TextColumn get banglaMeaning => text().nullable()();
  TextColumn get sourceReference => text()();
  TextColumn get benefitNote => text().nullable()();
  IntColumn get sortOrder => integer()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class DuaUserStates extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().nullable()();
  TextColumn get userId => text().nullable()();
  TextColumn get duaId => text().references(DuaEntries, #id)();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  TextColumn get personalNote => text().nullable()();
  TextColumn get syncStatus =>
      text().withDefault(Constant(SyncStatus.localOnly.value))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['UNIQUE(dua_id)'];
}
