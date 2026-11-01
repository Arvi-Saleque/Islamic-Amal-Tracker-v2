part of '../app_database.dart';

/// A goal of the user (planner phase 2, schema 31). Everything but the
/// title is optional: category, target date, note and milestones.
class Goals extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().clientDefault(() => const Uuid().v4())();
  TextColumn get userId => text().nullable()();
  TextColumn get title => text()();
  TextColumn get note => text().nullable()();

  /// A built-in life category key (`LifeCategoryDefault`) or a
  /// [LifeCategories] id; null = no category.
  TextColumn get category => text().nullable()();
  TextColumn get targetDate =>
      text().map(const CalendarDayConverter()).nullable()();

  /// When the user marked the goal reached; null = still active.
  DateTimeColumn get completedAt => dateTime().nullable()();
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

/// One step of a goal (optional).
class GoalMilestones extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().clientDefault(() => const Uuid().v4())();
  TextColumn get userId => text().nullable()();
  TextColumn get goalId => text().references(Goals, #id)();
  TextColumn get title => text()();
  TextColumn get targetDate =>
      text().map(const CalendarDayConverter()).nullable()();
  DateTimeColumn get doneAt => dateTime().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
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

/// A task: on a day (optional), at a routine time (optional, a
/// `RoutineTimeKey` value such as `after_dhuhr` or `time:<id>`), for a goal
/// and one of its milestones (both optional).
class PlanTasks extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().clientDefault(() => const Uuid().v4())();
  TextColumn get userId => text().nullable()();
  TextColumn get title => text()();
  TextColumn get note => text().nullable()();

  /// A [Goals] id; no foreign key, so a task outlives a removed goal row
  /// from another phone (it then shows without a goal).
  TextColumn get goalId => text().nullable()();

  /// A [GoalMilestones] id of the same goal.
  TextColumn get milestoneId => text().nullable()();
  TextColumn get day => text().map(const CalendarDayConverter()).nullable()();
  TextColumn get timeKey => text().nullable()();
  IntColumn get estimateMinutes => integer().nullable()();

  /// Used when the task has no goal; otherwise the goal's category shows.
  TextColumn get category => text().nullable()();
  DateTimeColumn get doneAt => dateTime().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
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

/// The weekly review of one week (planner phase 2c, schema 32): one row per
/// week, made when the user finishes the review or puts the card away.
class WeeklyReviews extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().clientDefault(() => const Uuid().v4())();
  TextColumn get userId => text().nullable()();

  /// The first day of the reviewed week.
  TextColumn get weekStart => text().map(const CalendarDayConverter())();

  /// JSON list of [Goals] remote ids chosen as the next week's focus.
  TextColumn get focusGoalIds => text().withDefault(const Constant('[]'))();
  TextColumn get wentWell => text().nullable()();
  TextColumn get toChange => text().nullable()();

  /// When the user finished the review.
  DateTimeColumn get completedAt => dateTime().nullable()();

  /// When the user chose "not this week" on the review card.
  DateTimeColumn get dismissedAt => dateTime().nullable()();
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

/// A focus session (phase 3a, schema 33): a timer run or time the user
/// wrote down, optionally for a goal, task, routine time and category.
class FocusSessions extends Table {
  TextColumn get id => text()();
  TextColumn get remoteId => text().clientDefault(() => const Uuid().v4())();
  TextColumn get userId => text().nullable()();

  /// The local day the time counts for.
  TextColumn get day => text().map(const CalendarDayConverter())();

  /// `pomodoro`, `countdown`, `stopwatch`, `block` or `manual`.
  TextColumn get mode => text()();

  /// `timer` or `manual`.
  TextColumn get source => text()();
  DateTimeColumn get startedAt => dateTime().nullable()();
  DateTimeColumn get endedAt => dateTime().nullable()();
  IntColumn get plannedMinutes => integer().nullable()();

  /// Focused time (pauses and breaks left out).
  IntColumn get focusSeconds => integer()();
  TextColumn get category => text().nullable()();

  /// [Goals] / [PlanTasks] ids (no foreign keys, like tasks).
  TextColumn get goalId => text().nullable()();
  TextColumn get taskId => text().nullable()();

  /// A `RoutineTimeKey` value (`after_fajr`, `time:<id>`).
  TextColumn get timeKey => text().nullable()();
  TextColumn get note => text().nullable()();
  IntColumn get interruptions => integer().withDefault(const Constant(0))();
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
