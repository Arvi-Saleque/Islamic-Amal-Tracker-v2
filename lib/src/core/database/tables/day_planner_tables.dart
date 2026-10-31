part of '../app_database.dart';

/// Life categories the user added. The built-in ones (ibadah, study, ...)
/// live in code (`LifeCategoryDefaults`), so two phones never create two
/// copies of them.
class LifeCategories extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().clientDefault(() => const Uuid().v4())();
  TextColumn get userId => text().nullable()();
  TextColumn get name => text()();
  TextColumn get iconKey => text()();
  TextColumn get colorKey => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  TextColumn get syncStatus =>
      text().clientDefault(() => SyncStatus.localOnly.value)();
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

/// A time block of the day planner. Start and end are each a fixed minute
/// of the day or an offset from a prayer (`PlanAnchor`).
class PlanBlocks extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().clientDefault(() => const Uuid().v4())();
  TextColumn get userId => text().nullable()();
  TextColumn get title => text()();
  TextColumn get note => text().nullable()();

  /// A built-in category key (`LifeCategoryDefaults`) or a [LifeCategories]
  /// id.
  TextColumn get category => text()();
  TextColumn get startAnchor => text()();
  IntColumn get startMinutes => integer()();
  TextColumn get endAnchor => text()();
  IntColumn get endMinutes => integer()();

  /// 7-bit mask, bit 0 = Monday (`PlanRepeat.mask`).
  IntColumn get weekdaysMask => integer().withDefault(const Constant(127))();

  /// Set for a one-off block.
  TextColumn get onDate =>
      text().map(const CalendarDayConverter()).nullable()();

  /// Minutes before the start to remind; null = no reminder (phase 1c).
  IntColumn get reminderOffsetMinutes => integer().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();

  /// Schema 30: set when the row is the user's change of a built-in routine
  /// time (a `RoutineSlot` value such as `after_fajr`); null for the user's
  /// own blocks. One live row per key (`uq_plan_blocks_builtin_key`, and
  /// per user on the server). Archived = the built-in time is back to its
  /// default. See docs/notes/time_system_design.md.
  TextColumn get builtinKey => text().nullable()();
  TextColumn get syncStatus =>
      text().clientDefault(() => SyncStatus.localOnly.value)();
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

/// Done / partial / skipped for one block on one day. One row per block and
/// day (unique index `uq_block_day_statuses_block_day`).
@DataClassName('BlockDayStatus')
class BlockDayStatuses extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().clientDefault(() => const Uuid().v4())();
  TextColumn get userId => text().nullable()();
  TextColumn get blockId => text().references(PlanBlocks, #id)();
  TextColumn get day => text().map(const CalendarDayConverter())();
  TextColumn get status => text()();
  TextColumn get note => text().nullable()();
  TextColumn get syncStatus =>
      text().clientDefault(() => SyncStatus.localOnly.value)();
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
