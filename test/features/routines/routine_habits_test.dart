import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_provider.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_habit_filter.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_en.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/day_plan.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/domain/routine_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/routines/presentation/models/routine_item_progress.dart';
import 'package:islamic_amal_tracker_v2/src/features/routines/presentation/providers/routine_progress_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/routines/presentation/widgets/routine_helpers.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/data/day_detail/day_detail_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/models/routine_widget_snapshot.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/services/routine_widget_snapshot_service.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// Routine habits (2026-11-18): they show only in the routine and stay out
/// of the amal lists and stats.
void main() {
  late AppDatabase database;
  late TrackerRepository repository;
  final day = DateTime(2026, 11, 18);
  final asr = RoutineTimeKey.builtin(RoutineSlot.afterAsr);

  setUpAll(() async {
    await initializeDateFormatting('en');
  });

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = buildTestTrackerRepository(
      database: database,
      idGenerator: IdGenerator(),
    );
  });

  tearDown(() async {
    await database.close();
  });

  Future<TrackerItem> itemOf(String id) => (database.select(
    database.trackerItems,
  )..where((item) => item.id.equals(id))).getSingle();

  Future<String> amalItem(String title) async {
    final categoryId = await repository.createCategory(
      section: TrackerSection.dailyAmal,
      name: 'Daily',
      iconKey: 'checklist',
      colorToken: 'amal',
    );
    return repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: categoryId,
      title: title,
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );
  }

  test('a habit stays out of the amal lists and their logs', () async {
    final walk = await repository.createRoutineHabit(
      title: ' Walk ',
      keys: [asr],
    );
    final gym = await repository.createRoutineHabit(title: 'Gym');

    final item = await itemOf(walk);
    expect(item.section, TrackerSection.habit.value);
    expect(item.title, 'Walk');
    expect(RoutineTimeKey.listFromValue(item.routineSlot), [asr]);
    final gymItem = await itemOf(gym);
    expect(gymItem.categoryId, item.categoryId, reason: 'one hidden category');

    expect(await repository.getItems(TrackerSection.dailyAmal), isEmpty);
    expect(await repository.getCategories(TrackerSection.dailyAmal), isEmpty);

    await repository.setDailyAmalCompletion(
      trackerItemId: walk,
      date: day,
      isCompleted: true,
    );
    expect(await repository.watchDailyAmalLogsForDate(day).first, isEmpty);
    final ticks = await repository.watchRoutineTickLogsForDate(day).first;
    expect(ticks.single.trackerItemId, walk);
    expect(ticks.single.isCompleted, isTrue);

    final report = await DayDetailRepository(database).loadDay(day);
    expect(report.amals.where((a) => a.trackerItemId == walk), isEmpty);
  });

  test('the routine shows a habit and its tick', () async {
    final walk = await repository.createRoutineHabit(
      title: 'Walk',
      keys: [asr],
    );
    await repository.setDailyAmalCompletion(
      trackerItemId: walk,
      date: day,
      isCompleted: true,
    );
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        trackerRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    final sub = container.listen(routineProgressForDayProvider(day), (_, _) {});
    for (var i = 0; i < 200 && !sub.read().hasValue; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    final Map<RoutineTimeKey, RoutineSlotSummary> map = sub.read().requireValue;
    final entry = map[asr]!.items.single;
    expect(entry.item.id, walk);
    expect(entry.isComplete, isTrue);
    expect(routineItemCategory(entry.item), RoutineItemCategory.habit);
  });

  test('an amal moves to habits and back with its ticks', () async {
    final id = await amalItem('Eat dates');
    final before = await itemOf(id);
    await repository.setDailyAmalCompletion(
      trackerItemId: id,
      date: day,
      isCompleted: true,
    );

    await repository.setRoutineHabit(id, habit: true);
    final habit = await itemOf(id);
    expect(habit.section, TrackerSection.habit.value);
    expect(habit.categoryId, isNot(before.categoryId));
    expect(habit.version, before.version + 1);
    expect(await repository.getItems(TrackerSection.dailyAmal), isEmpty);
    expect(
      (await repository.watchRoutineTickLogsForDate(day).first).single.id,
      isNotEmpty,
    );

    await repository.setRoutineHabit(id, habit: false);
    final back = await itemOf(id);
    expect(back.section, TrackerSection.dailyAmal.value);
    expect(back.categoryId, before.categoryId);
    expect(back.metadataJson ?? '', isNot(contains('habitFromCategoryId')));
    expect(
      (await repository.watchDailyAmalLogsForDate(day).first)
          .single
          .isCompleted,
      isTrue,
    );
  });

  test('a habit can be renamed', () async {
    final id = await repository.createRoutineHabit(title: 'Walk');
    await repository.renameTrackerItem(id, '  Evening walk ');
    expect((await itemOf(id)).title, 'Evening walk');
    await expectLater(
      repository.renameTrackerItem(id, '  '),
      throwsArgumentError,
    );
  });

  test('the routine kinds of habits and self-review items', () async {
    final walk = await repository.createRoutineHabit(title: 'Walk');
    final item = await itemOf(walk);
    expect(routineItemCategory(item), RoutineItemCategory.habit);
    expect(
      routineItemCategory(item.copyWith(section: 'gunah')),
      RoutineItemCategory.reflection,
    );
    expect(
      routineItemCategory(item.copyWith(section: 'reflection')),
      RoutineItemCategory.reflection,
    );
    expect(
      routineItemCategory(item.copyWith(section: 'daily_amal')),
      RoutineItemCategory.amal,
    );
    expect(RoutineItemCategory.values, [
      RoutineItemCategory.amal,
      RoutineItemCategory.dhikr,
      RoutineItemCategory.reading,
      RoutineItemCategory.dua,
      RoutineItemCategory.habit,
      RoutineItemCategory.reflection,
    ]);
    expect(routineHabitCategoryIconKey, 'routine_habit');
  });

  test('the routine widget shows a habit as a tick row', () async {
    final timeKey = RoutineTimeKey.custom('b1');
    final walk = await repository.createRoutineHabit(
      title: 'Walk',
      keys: [timeKey],
    );
    await repository.setDailyAmalCompletion(
      trackerItemId: walk,
      date: day,
      isCompleted: true,
    );
    const fixed = PlanAnchor.fixed;
    const rule = PlanBlockRule(
      id: 'b1',
      title: 'Evening',
      category: 'study',
      start: PlanTimePoint(anchor: fixed, minutes: 1080),
      end: PlanTimePoint(anchor: fixed, minutes: 1140),
      repeat: PlanRepeat(),
    );
    final snapshot = buildRoutineWidgetSnapshot(
      snapshotDateIso: '2026-11-18',
      localeCode: 'en',
      l10n: AppLocalizationsEn(),
      tokens: AppTheme.tokensForPreset(AppThemePreset.iamLight),
      plan: DayPlan(
        day: day,
        prayers: const [],
        blocks: [
          PlannedBlock(
            rule: rule,
            span: const PlanBlockSpan(1080, 1140),
            statusDay: day,
            overlappingPrayers: const [],
          ),
        ],
      ),
      timesByRuleId: {
        'b1': RoutineTime(
          key: timeKey,
          start: const PlanTimePoint(anchor: fixed, minutes: 1080),
          end: const PlanTimePoint(anchor: fixed, minutes: 1140),
          repeat: const PlanRepeat(),
          category: 'study',
          title: 'Evening',
        ),
      },
      itemsByTime: {
        timeKey: [await itemOf(walk)],
      },
      amalLogs: await repository.watchRoutineTickLogsForDate(day).first,
      dhikrLogs: const [],
      prayerLogs: const [],
      statuses: const {},
      previousDateIso: '2026-11-17',
      previousAmalLogs: const [],
      previousDhikrLogs: const [],
    );
    final row = snapshot.rows.singleWhere((r) => r.id == walk);
    expect(row.state, RoutineWidgetRowState.done);
    expect(row.countLabel, isEmpty);
  });
}
