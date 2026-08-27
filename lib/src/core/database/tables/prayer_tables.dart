part of '../app_database.dart';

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
  TextColumn get remoteId => text().clientDefault(() => const Uuid().v4())();
  TextColumn get userId => text().nullable()();
  TextColumn get prayerDate => text().map(const CalendarDayConverter())();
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
  DateTimeColumn get loggedAt => dateTime().nullable()();
  DateTimeColumn get completedAt => dateTime().nullable()();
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
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['UNIQUE(prayer_date, prayer_name)'];
}

class PrayerTimeCaches extends Table {
  DateTimeColumn get date => dateTime()();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();
  TextColumn get calculationMethod => text()();
  TextColumn get madhab => text()();
  TextColumn get highLatitudeRule => text()();
  TextColumn get timezone => text()();

  TextColumn get methodName => text()();
  TextColumn get fajr => text()();
  TextColumn get sunrise => text()();
  TextColumn get dhuhr => text()();
  TextColumn get asr => text()();
  TextColumn get maghrib => text()();
  TextColumn get isha => text()();

  @override
  Set<Column<Object>> get primaryKey => {
    date,
    latitude,
    longitude,
    calculationMethod,
    madhab,
    highLatitudeRule,
  };
}
