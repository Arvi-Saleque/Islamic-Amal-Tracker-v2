import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_bn.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/amal_challenge_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/domain/amal_challenge.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/day_plan.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/data/routine_amal_set.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/domain/routine_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/routine_times_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/dhikr/utils/dhikr_tap_target.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// The user's rule (2026-12-07): a dhikr with its own count in a routine
/// time counts only while that time runs; once over, "✓ করেছিলাম" marks it
/// done until that midnight; later days are closed.
void main() {
  final day = DateTime(2026, 12, 7);
  final fajr = RoutineTimeKey.builtin(RoutineSlot.afterFajr);
  final maghrib = RoutineTimeKey.builtin(RoutineSlot.afterMaghrib);

  RoutineDayView viewOf(DateTime date) {
    final byId = <String, RoutineTime>{};
    final rules = <PlanBlockRule>[];
    for (final time in resolveRoutineTimes(const [])) {
      for (final rule in time.toPlanRules()) {
        byId[rule.id] = time;
        rules.add(rule);
      }
    }
    return RoutineDayView(
      plan: buildDayPlan(
        day: date,
        rules: rules,
        yesterday: PrayerMinutes.fallback,
        today: PrayerMinutes.fallback,
        tomorrow: PrayerMinutes.fallback,
      ),
      timesByRuleId: byId,
      estimated: true,
      timezone: '',
    );
  }

  DateTime at(DateTime date, int minute) =>
      DateTime(date.year, date.month, date.day).add(Duration(minutes: minute));

  late AppDatabase database;
  late TrackerRepository tracker;
  late TrackerItem hasbi;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    final deviceIdService = SyncDeviceIdService(
      SyncMetadataDao(database),
      localStore: MemorySyncDeviceIdLocalStore(),
    );
    final outboxWriter = SyncOutboxWriter(SyncOutboxDao(database));
    tracker = buildTestTrackerRepository(
      database: database,
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
    );
    final settings = SettingsRepository(
      database: database,
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
    );
    await database.seedInitialData();
    final today = DateTime.now();
    await AmalChallengeService(
      tracker: tracker,
      amalSet: RoutineAmalSetService(tracker),
      settings: settings,
    ).join(
      AppLocalizationsBn(),
      niyamahChallenge,
      DateTime(today.year, today.month, today.day),
    );
    hasbi = (await tracker.getItems(
      TrackerSection.dhikr,
    )).firstWhere((item) => item.title.contains('হাসবি'));
  });
  tearDown(() => database.close());

  test('minutes into a day: past 1440 on an earlier day', () {
    expect(dhikrMinutesIntoDay(day, at(day, 75)), 75);
    expect(dhikrMinutesIntoDay(day, at(day, 1440 + 30)), 1470);
    expect(dhikrMinutesIntoDay(day, at(day, -60)), -60);
  });

  test('a timed dhikr: closed before, open during, over after', () {
    final view = viewOf(day);
    final span = dhikrTimeSpan(view, maghrib)!;
    DhikrTimeGate gate(int minute) => dhikrTimeGate(
      item: hasbi,
      key: maghrib,
      view: view,
      date: day,
      now: at(day, minute),
    );

    // 10:50 in the morning: Maghrib has not come (the owner's video).
    final early = gate(10 * 60 + 50);
    expect(early.state, DhikrTimeGateState.notYet);
    expect(early.start, span.start);
    expect(gate(span.start).isOpen, isTrue);
    expect(gate(span.end - 1).isOpen, isTrue);

    final late = gate(span.end);
    expect(late.state, DhikrTimeGateState.over);
    expect(late.canMarkDone, isTrue);
    expect(gate(1439).canMarkDone, isTrue);

    // The next day it is closed for good.
    expect(gate(1440 + 60).state, DhikrTimeGateState.over);
    expect(gate(1440 + 60).canMarkDone, isFalse);
  });

  test('no clock: open (a count is never lost to missing prayer times)', () {
    expect(
      dhikrTimeGate(
        item: hasbi,
        key: maghrib,
        view: null,
        date: day,
        now: at(day, 600),
      ).isOpen,
      isTrue,
    );
  });

  test('a dhikr without its own count in a time is open all day', () async {
    final astaghfir = (await tracker.getItems(
      TrackerSection.dhikr,
    )).firstWhere((item) => item.routineSlot == null);
    expect(
      dhikrTimeGate(
        item: astaghfir,
        key: null,
        view: viewOf(day),
        date: day,
        now: at(day, 600),
      ).isOpen,
      isTrue,
    );
  });

  test('"+" without a time: a missed Fajr is not made up later', () {
    final view = viewOf(day);
    final fajrSpan = dhikrTimeSpan(view, fajr)!;
    final maghribSpan = dhikrTimeSpan(view, maghrib)!;
    DhikrTapTarget tap(int minute) => dhikrTapTargetFor(
      item: hasbi,
      log: null,
      view: view,
      date: day,
      now: at(day, minute),
    );
    expect(tap(fajrSpan.start).slot, fajr);
    expect(tap(fajrSpan.end + 10).blocked, DhikrTapBlock.notStarted);
    expect(tap(maghribSpan.start).slot, maghrib);
    expect(tap(maghribSpan.end + 10).blocked, DhikrTapBlock.timeOver);
    // A past day: every time over.
    expect(
      dhikrTapTargetFor(
        item: hasbi,
        log: null,
        view: viewOf(day),
        date: day,
        now: at(day, 1440 + 600),
      ).blocked,
      DhikrTapBlock.timeOver,
    );
  });

  test(
    '"✓ করেছিলাম" fills the times at once; markable only those over',
    () async {
      final view = viewOf(day);
      final maghribSpan = dhikrTimeSpan(view, maghrib)!;
      Future<DhikrLog?> log() => (database.select(
        database.dhikrLogs,
      )..where((l) => l.trackerItemId.equals(hasbi.id))).getSingleOrNull();

      final today = DateTime.now();
      final logDay = DateTime(today.year, today.month, today.day);
      await tracker.addDhikrCount(
        trackerItemId: hasbi.id,
        date: logDay,
        amount: 3,
        targetCount: 14,
        routineSlot: fajr,
      );
      // Between Fajr and Maghrib only Fajr may be marked.
      expect(
        dhikrMarkableTimes(
          item: hasbi,
          log: await log(),
          view: view,
          date: day,
          now: at(day, 12 * 60),
        ),
        [fajr],
      );
      // After Maghrib both.
      expect(
        dhikrMarkableTimes(
          item: hasbi,
          log: await log(),
          view: view,
          date: day,
          now: at(day, maghribSpan.end + 5),
        ),
        [fajr, maghrib],
      );

      await tracker.markDhikrTimesDone(
        trackerItemId: hasbi.id,
        date: logDay,
        targets: {fajr: 7, maghrib: 7},
        targetCount: 14,
      );
      final counts = DhikrLogCounts.of(await log());
      expect(counts.sessionCounts[fajr.value], 7);
      expect(counts.sessionCounts[maghrib.value], 7);
      expect(counts.completedCount, 14);
    },
  );

  test('"✓ করেছিলাম" uses a day count no time holds first', () async {
    final today = DateTime.now();
    final logDay = DateTime(today.year, today.month, today.day);
    // Older data: 5 counted for the day alone.
    await tracker.addDhikrCount(
      trackerItemId: hasbi.id,
      date: logDay,
      amount: 5,
      targetCount: 14,
    );
    await tracker.markDhikrTimesDone(
      trackerItemId: hasbi.id,
      date: logDay,
      targets: {fajr: 7},
      targetCount: 14,
    );
    final counts = DhikrLogCounts.of(
      await (database.select(
        database.dhikrLogs,
      )..where((l) => l.trackerItemId.equals(hasbi.id))).getSingleOrNull(),
    );
    expect(counts.sessionCounts[fajr.value], 7);
    // 5 + 7 would count the same taps twice: 7 in all.
    expect(counts.completedCount, 7);
  });
}
