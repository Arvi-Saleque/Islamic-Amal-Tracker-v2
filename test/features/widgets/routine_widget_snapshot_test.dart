import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_en.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/data/day_planner_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/day_plan.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/domain/routine_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/models/routine_widget_snapshot.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/services/routine_widget_snapshot_service.dart';

import '../../helpers/tracker_repository_test_factory.dart';

void main() {
  late AppDatabase database;
  late TrackerRepository repository;

  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('bn');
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

  const fixed = PlanAnchor.fixed;
  PlanBlockRule rule(String id, String title, int start, int end) =>
      PlanBlockRule(
        id: id,
        title: title,
        category: 'study',
        start: PlanTimePoint(anchor: fixed, minutes: start),
        end: PlanTimePoint(anchor: fixed, minutes: end),
        repeat: const PlanRepeat(),
      );

  test('lays out prayers, times and their items in time order', () async {
    final day = DateTime(2026, 11, 9);
    final categoryId = await repository.createCategory(
      section: TrackerSection.dailyAmal,
      name: 'Custom',
      iconKey: 'checklist',
      colorToken: 'amal',
    );
    final amalId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: categoryId,
      title: 'Surah Yasin',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );
    final dhikrCategory = await repository.createCategory(
      section: TrackerSection.dhikr,
      name: 'Dhikr',
      iconKey: 'checklist',
      colorToken: 'dhikr',
    );
    final dhikrId = await repository.createTrackerItem(
      section: TrackerSection.dhikr,
      categoryId: dhikrCategory,
      title: 'SubhanAllah',
      trackerType: TrackerType.counter,
      targetValue: 33,
      iconKey: 'checklist',
      colorToken: 'dhikr',
    );
    await repository.setDailyAmalCompletion(
      trackerItemId: amalId,
      date: day,
      isCompleted: true,
    );
    final items = [
      ...await repository.getItems(TrackerSection.dailyAmal),
      ...await repository.getItems(TrackerSection.dhikr),
    ];

    final own = rule('b1', 'Study', 600, 630);
    final withItems = rule('b2', 'After Asr', 960, 990);
    final timeKey = RoutineTimeKey.custom('b2');
    final plan = DayPlan(
      day: day,
      prayers: const [
        PrayerSpot(prayer: 'fajr', span: PlanBlockSpan(300, 320)),
        PrayerSpot(prayer: 'asr', span: PlanBlockSpan(930, 950)),
      ],
      blocks: [
        PlannedBlock(
          rule: own,
          span: const PlanBlockSpan(600, 630),
          statusDay: day,
          overlappingPrayers: const [],
        ),
        PlannedBlock(
          rule: withItems,
          span: const PlanBlockSpan(960, 990),
          statusDay: day,
          overlappingPrayers: const [],
        ),
      ],
    );

    final times = {
      'b2': RoutineTime(
        key: timeKey,
        start: const PlanTimePoint(anchor: fixed, minutes: 960),
        end: const PlanTimePoint(anchor: fixed, minutes: 990),
        repeat: const PlanRepeat(),
        category: 'study',
        title: 'After Asr',
      ),
    };
    final statuses = {
      DayPlannerRepository.statusKey('b1', day): BlockDayState.done,
    };
    RoutineWidgetSnapshot build(String localeCode, List<DailyAmalLog> logs) =>
        buildRoutineWidgetSnapshot(
          snapshotDateIso: '2026-11-09',
          localeCode: localeCode,
          l10n: AppLocalizationsEn(),
          tokens: AppTheme.tokensForPreset(AppThemePreset.iamLight),
          plan: plan,
          timesByRuleId: times,
          itemsByTime: {timeKey: items},
          amalLogs: logs,
          dhikrLogs: const [],
          prayerLogs: const [],
          statuses: statuses,
        );

    final snapshot = build(
      'en',
      await repository.watchDailyAmalLogsForDate(day).first,
    );

    expect(snapshot.rows.map((r) => r.id), [
      'fajr',
      'b1',
      'asr',
      'b2',
      amalId,
      dhikrId,
    ]);
    final own1 = snapshot.rows[1];
    expect(own1.kind, RoutineWidgetRowKind.time);
    expect(own1.state, RoutineWidgetRowState.done);
    expect(own1.stateLabel, 'Done');
    final timeRow = snapshot.rows[3];
    expect(timeRow.countLabel, '1/2');
    expect(timeRow.state, RoutineWidgetRowState.partial);
    expect(snapshot.rows[4].state, RoutineWidgetRowState.done);
    expect(snapshot.rows[5].countLabel, '0/33');
    expect(snapshot.rows[0].state, RoutineWidgetRowState.open);
    // 2 prayers + 2 items, 1 done.
    expect(snapshot.progressPercent, 25);
    expect(RoutineWidgetSnapshot.fromJson(snapshot.toJson()).rows.length, 6);

    // Bangla digits; nothing done in the logs-free build.
    final bn = build('bn', const []);
    expect(bn.rows[3].countLabel, '০/২');
    expect(bn.progressLabel, '০%');
  });

  // Routine review #7 and #9 (2026-11-18).
  test('a time carried over shows the day before; a dhikr with its own '
      'target counts the time', () async {
    final day = DateTime(2026, 11, 9);
    final yesterday = DateTime(2026, 11, 8);
    final timeKey = RoutineTimeKey.custom('b2');
    final categoryId = await repository.createCategory(
      section: TrackerSection.dailyAmal,
      name: 'Custom',
      iconKey: 'checklist',
      colorToken: 'amal',
    );
    final amalId = await repository.createTrackerItem(
      section: TrackerSection.dailyAmal,
      categoryId: categoryId,
      title: 'Sleep dua',
      trackerType: TrackerType.boolean,
      iconKey: 'checklist',
      colorToken: 'amal',
    );
    final dhikrCategory = await repository.createCategory(
      section: TrackerSection.dhikr,
      name: 'Dhikr',
      iconKey: 'checklist',
      colorToken: 'dhikr',
    );
    final dhikrId = await repository.createTrackerItem(
      section: TrackerSection.dhikr,
      categoryId: dhikrCategory,
      title: 'SubhanAllah',
      trackerType: TrackerType.counter,
      targetValue: 33,
      iconKey: 'checklist',
      colorToken: 'dhikr',
      metadataJson: '{"slot_targets":{"${timeKey.value}":11}}',
    );
    // Done last night.
    await repository.setDailyAmalCompletion(
      trackerItemId: amalId,
      date: yesterday,
      isCompleted: true,
    );
    await repository.addDhikrCount(
      trackerItemId: dhikrId,
      date: yesterday,
      amount: 11,
      routineSlot: timeKey,
    );
    final items = [
      ...await repository.getItems(TrackerSection.dailyAmal),
      ...await repository.getItems(TrackerSection.dhikr),
    ];

    final night = rule('b2', 'Night', 1380, 1500);
    final plan = DayPlan(
      day: day,
      prayers: const [],
      blocks: [
        PlannedBlock(
          rule: night,
          span: const PlanBlockSpan(0, 60),
          statusDay: yesterday,
          overlappingPrayers: const [],
          carriedOver: true,
        ),
        PlannedBlock(
          rule: night,
          span: const PlanBlockSpan(1380, 1500),
          statusDay: day,
          overlappingPrayers: const [],
        ),
      ],
    );
    final snapshot = buildRoutineWidgetSnapshot(
      snapshotDateIso: '2026-11-09',
      localeCode: 'en',
      l10n: AppLocalizationsEn(),
      tokens: AppTheme.tokensForPreset(AppThemePreset.iamLight),
      plan: plan,
      timesByRuleId: {
        'b2': RoutineTime(
          key: timeKey,
          start: const PlanTimePoint(anchor: fixed, minutes: 1380),
          end: const PlanTimePoint(anchor: fixed, minutes: 1500),
          repeat: const PlanRepeat(),
          category: 'study',
          title: 'Night',
        ),
      },
      itemsByTime: {timeKey: items},
      amalLogs: await repository.watchDailyAmalLogsForDate(day).first,
      dhikrLogs: await repository.watchDhikrLogsForDate(day).first,
      prayerLogs: const [],
      statuses: const {},
      previousDateIso: '2026-11-08',
      previousAmalLogs: await repository
          .watchDailyAmalLogsForDate(yesterday)
          .first,
      previousDhikrLogs: await repository
          .watchDhikrLogsForDate(yesterday)
          .first,
    );

    final rows = snapshot.rows;
    expect(rows.map((r) => r.id), [
      'b2',
      amalId,
      dhikrId,
      'b2',
      amalId,
      dhikrId,
    ]);
    // Last night's time: the day before's marks, and marked on it.
    expect(rows[0].state, RoutineWidgetRowState.done);
    expect(rows[1].state, RoutineWidgetRowState.done);
    expect(rows[1].dateIso, '2026-11-08');
    expect(rows[2].countLabel, '11/11');
    expect(rows[2].slotOwn, isTrue);
    expect(rows[2].slot, timeKey.value);
    // Tonight's time: nothing yet; the dhikr counts to the time's 11.
    expect(rows[4].state, RoutineWidgetRowState.open);
    expect(rows[4].dateIso, isEmpty);
    expect(rows[5].countLabel, '0/11');
    // Today's progress leaves last night out.
    expect(snapshot.progressPercent, 0);
    final back = RoutineWidgetSnapshot.fromJson(snapshot.toJson()).rows[2];
    expect(back.slotOwn, isTrue);
    expect(back.dateIso, '2026-11-08');
  });
}
