import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'database_enums.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    PrayerDefinitions,
    PrayerLogs,
    TrackerCategories,
    TrackerItems,
    DailyAmalLogs,
    DhikrLogs,
    ReadingLogs,
    GunahLogs,
    DuaCategories,
    DuaEntries,
    DuaUserStates,
    ReminderRules,
    KazaTrackers,
    KazaLogs,
    AppSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (migrator, from, to) async {
      if (from < 2) {
        await migrator.createTable(duaCategories);
        await migrator.createTable(duaEntries);
        await migrator.createTable(duaUserStates);
      }
      if (from < 3) {
        await migrator.createTable(reminderRules);
      }
      if (from < 4) {
        await migrator.createTable(kazaTrackers);
        await migrator.createTable(kazaLogs);
      }
      if (from < 5) {
        await migrator.createTable(appSettings);
      }
      if (from < 6) {
        await migrator.addColumn(reminderRules, reminderRules.anchorPrayer);
        await migrator.addColumn(reminderRules, reminderRules.anchorOffset);
      }
      if (from < 7) {
        await migrator.addColumn(trackerItems, trackerItems.routineSlot);
      }
    },
  );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'amal_tracker.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}

class PrayerDefinitions extends Table {
  TextColumn get id => text()();
  TextColumn get prayerName => text()();
  TextColumn get displayNameKey => text()();
  IntColumn get displayOrder => integer()();
  IntColumn get fardRakat => integer()();
  IntColumn get sunnahBeforeRakat => integer()();
  IntColumn get sunnahAfterRakat => integer()();
  BoolColumn get hasWitr => boolean().withDefault(const Constant(false))();
  IntColumn get witrRakat => integer().withDefault(const Constant(0))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['UNIQUE(prayer_name)'];
}

class PrayerLogs extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().nullable()();
  TextColumn get userId => text().nullable()();
  DateTimeColumn get prayerDate => dateTime()();
  TextColumn get prayerName => text()();
  IntColumn get fardRakat => integer()();
  TextColumn get fardStatus =>
      text().withDefault(Constant(FardStatus.notMarked.value))();
  TextColumn get punctualityStatus =>
      text().withDefault(Constant(PunctualityStatus.notApplicable.value))();
  TextColumn get jamaatStatus =>
      text().withDefault(Constant(JamaatStatus.notApplicable.value))();
  IntColumn get sunnahBeforeRakat => integer().withDefault(const Constant(0))();
  TextColumn get sunnahBeforeStatus =>
      text().withDefault(Constant(SunnahStatus.notApplicable.value))();
  IntColumn get sunnahAfterRakat => integer().withDefault(const Constant(0))();
  TextColumn get sunnahAfterStatus =>
      text().withDefault(Constant(SunnahStatus.notApplicable.value))();
  IntColumn get witrRakat => integer().withDefault(const Constant(0))();
  TextColumn get witrStatus =>
      text().withDefault(Constant(WitrStatus.notApplicable.value))();
  BoolColumn get isJumuah => boolean().withDefault(const Constant(false))();
  TextColumn get jumuahStatus =>
      text().withDefault(Constant(JumuahStatus.notMarked.value))();
  TextColumn get note => text().nullable()();
  TextColumn get syncStatus =>
      text().withDefault(Constant(SyncStatus.localOnly.value))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['UNIQUE(prayer_date, prayer_name)'];
}

class TrackerCategories extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().nullable()();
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
      text().withDefault(Constant(SyncStatus.localOnly.value))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class TrackerItems extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().nullable()();
  TextColumn get userId => text().nullable()();
  TextColumn get section => text()();
  TextColumn get categoryId => text().references(TrackerCategories, #id)();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  TextColumn get trackerType => text()();
  RealColumn get targetValue => real().nullable()();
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
      text().withDefault(Constant(SyncStatus.localOnly.value))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class DailyAmalLogs extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().nullable()();
  TextColumn get userId => text().nullable()();
  TextColumn get trackerItemId => text().references(TrackerItems, #id)();
  DateTimeColumn get logDate => dateTime()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  TextColumn get note => text().nullable()();
  TextColumn get syncStatus =>
      text().withDefault(Constant(SyncStatus.localOnly.value))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['UNIQUE(tracker_item_id, log_date)'];
}

class DhikrLogs extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().nullable()();
  TextColumn get userId => text().nullable()();
  TextColumn get trackerItemId => text().references(TrackerItems, #id)();
  DateTimeColumn get logDate => dateTime()();
  IntColumn get targetCount => integer().nullable()();
  IntColumn get completedCount => integer().withDefault(const Constant(0))();
  IntColumn get sessionCount => integer().withDefault(const Constant(0))();
  TextColumn get note => text().nullable()();
  TextColumn get syncStatus =>
      text().withDefault(Constant(SyncStatus.localOnly.value))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['UNIQUE(tracker_item_id, log_date)'];
}

class ReadingLogs extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().nullable()();
  TextColumn get userId => text().nullable()();
  TextColumn get trackerItemId => text().references(TrackerItems, #id)();
  DateTimeColumn get logDate => dateTime()();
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
  TextColumn get note => text().nullable()();
  TextColumn get syncStatus =>
      text().withDefault(Constant(SyncStatus.localOnly.value))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['UNIQUE(tracker_item_id, log_date)'];
}

class GunahLogs extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().nullable()();
  TextColumn get userId => text().nullable()();
  TextColumn get trackerItemId => text().references(TrackerItems, #id)();
  DateTimeColumn get logDate => dateTime()();
  TextColumn get status =>
      text().withDefault(Constant(GunahStatus.notMarked.value))();
  IntColumn get resistanceCount => integer().nullable()();
  TextColumn get note => text().nullable()();
  BoolColumn get isPrivate => boolean().withDefault(const Constant(true))();
  TextColumn get syncStatus =>
      text().withDefault(Constant(SyncStatus.localOnly.value))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['UNIQUE(tracker_item_id, log_date)'];
}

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
  TextColumn get syncStatus =>
      text().withDefault(Constant(SyncStatus.localOnly.value))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['UNIQUE(prayer_name, log_date)'];
}

class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
