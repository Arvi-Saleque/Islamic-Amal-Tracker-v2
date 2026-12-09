import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/domain/routine_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/daily_amal/models/amal_time_group.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/daily_amal/providers/amal_view_controller.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/widgets/anytime_more_hint.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/widgets/time_entries.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// The Dhikr and Reading pages' by-time view: an item in several routine
/// times is listed under each, and a time with its own target counts that
/// time's amount.
void main() {
  late AppDatabase database;
  late TrackerRepository tracker;
  final times = resolveRoutineTimes(const []);
  RoutineTime time(RoutineSlot slot) =>
      times.firstWhere((time) => time.builtin == slot);

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    await database.seedInitialData();
    tracker = buildTestTrackerRepository(database: database);
  });

  tearDown(() async {
    await database.close();
  });

  Future<TrackerItem> dhikr(
    String title,
    List<RoutineSlot> slots, {
    Map<String, double> slotTargets = const {},
    double target = 33,
  }) async {
    final category = (await tracker.getCategories(TrackerSection.dhikr)).first;
    final id = await tracker.createTrackerItem(
      section: TrackerSection.dhikr,
      categoryId: category.id,
      title: title,
      trackerType: TrackerType.counter,
      targetValue: target,
      unit: 'count',
      iconKey: 'repeat',
      colorToken: 'dhikr',
      metadataJson: slotTargets.isEmpty
          ? null
          : jsonEncode({'slot_targets': slotTargets}),
    );
    if (slots.isNotEmpty) {
      await tracker.setItemTimeKeys(
        trackerItemId: id,
        keys: [for (final slot in slots) RoutineTimeKey.builtin(slot)],
      );
    }
    return (await tracker.getItems(
      TrackerSection.dhikr,
    )).firstWhere((item) => item.id == id);
  }

  test('times come in day order', () {
    expect(
      [
        for (final time in routineTimesInDayOrder(
          times,
          PrayerMinutes.fallback,
        ))
          time.builtin,
      ],
      [for (final group in AmalTimeGroup.prayers) ...group.slots],
    );
  });

  test(
    'a dhikr in two times is under both; one with none is any time',
    () async {
      final both = await dhikr('SubhanAllah', [
        RoutineSlot.afterAsr,
        RoutineSlot.afterFajr,
      ]);
      final loose = await dhikr('Durood', const []);

      final sections = itemsByEveryTime(
        [both, loose],
        times,
        PrayerMinutes.fallback,
      );

      expect(
        [for (final s in sections) s.time?.builtin],
        [RoutineSlot.afterFajr, RoutineSlot.afterAsr, null],
      );
      expect(sections[0].items.single.id, both.id);
      expect(sections[1].items.single.id, both.id);
      expect(sections[2].items.single.id, loose.id);
      expect(sections[2].key, 'anytime');
    },
  );

  // "প্রতিবার" (2026-11-20): every time counts its own, the per-time count
  // (the old 33) or the time's own number.
  test('every time counts its own count', () async {
    final item = await dhikr(
      'SubhanAllah',
      [RoutineSlot.afterFajr, RoutineSlot.afterAsr],
      slotTargets: {RoutineSlot.afterAsr.value: 10},
    );
    final today = DateTime.now();
    await tracker.addDhikrCount(
      trackerItemId: item.id,
      date: today,
      amount: 10,
      routineSlot: RoutineTimeKey.builtin(RoutineSlot.afterAsr),
    );
    final log = await database.select(database.dhikrLogs).getSingle();
    final asr = time(RoutineSlot.afterAsr);
    final fajr = time(RoutineSlot.afterFajr);

    expect(ownTimeTarget(item, asr), 10);
    expect(ownTimeTarget(item, fajr), 33);
    expect(item.targetValue, 43);
    expect(sessionAmount(log.sessionCountsJson, asr), 10);
    expect(dhikrTimeProgress(item, log, asr), 1);
    // After Fajr counts its own 33: the 10 after Asr are not in it.
    expect(dhikrTimeProgress(item, log, fajr), 0);

    final progress = timeGroupProgress(
      itemsByEveryTime([item], times, PrayerMinutes.fallback),
      PrayerMinutes.fallback,
      (item, time) => dhikrTimeProgress(item, log, time),
    );
    expect(progress[AmalTimeGroup.asr]!.done, 1);
    expect(progress[AmalTimeGroup.asr]!.fraction, 1);
    expect(progress[AmalTimeGroup.fajr]!.done, 0);
    expect(progress[AmalTimeGroup.fajr]!.total, 1);
    expect(progress[AmalTimeGroup.fajr]!.fraction, 0);
    expect(progress[AmalTimeGroup.isha]!.total, 0);
  });

  // The Dhikr page's big counter in the by-time view (2026-11-18): a time
  // with its own target shows that time's count, like the routine's dhikr
  // session, so a full time never shows a count that was not saved.
  group('Dhikr page counter in a routine time', () {
    Future<DhikrLog?> log() =>
        database.select(database.dhikrLogs).getSingleOrNull();

    test(
      'a time with its own target: its count, cap, reset and undo',
      () async {
        // The day's target 100; after Fajr its own 33.
        final item = await dhikr(
          'SubhanAllah',
          [RoutineSlot.afterFajr],
          slotTargets: {RoutineSlot.afterFajr.value: 33},
          target: 100,
        );
        final fajr = time(RoutineSlot.afterFajr);
        final today = DateTime.now();

        // 20 counted with no time ("সব যিকির"), 33 into after Fajr.
        await tracker.addDhikrCount(
          trackerItemId: item.id,
          date: today,
          amount: 20,
          targetCount: 100,
        );
        await tracker.addDhikrCount(
          trackerItemId: item.id,
          date: today,
          amount: 33,
          targetCount: 100,
          routineSlot: fajr.key,
        );
        expect(dhikrCounterIn(item, await log(), fajr), (
          current: 33,
          target: 33,
          own: true,
        ));
        expect((await log())!.completedCount, 53);

        // The time is full: another tap is not saved, and the counter still
        // says 33/33 (it showed 33/100 before and let the tap through).
        await tracker.addDhikrCount(
          trackerItemId: item.id,
          date: today,
          amount: 1,
          targetCount: 100,
          routineSlot: fajr.key,
        );
        expect(dhikrCounterIn(item, await log(), fajr).current, 33);
        expect((await log())!.completedCount, 53);

        // Reset takes only this time's count; undo puts everything back.
        final before = DhikrLogCounts.of(await log());
        await tracker.setDhikrSlotCount(
          trackerItemId: item.id,
          date: today,
          routineSlot: fajr.key,
          count: 0,
          targetCount: 100,
        );
        expect(dhikrCounterIn(item, await log(), fajr).current, 0);
        expect((await log())!.completedCount, 20);

        await tracker.restoreDhikrLog(
          trackerItemId: item.id,
          date: today,
          counts: before,
          targetCount: 100,
        );
        expect(dhikrCounterIn(item, await log(), fajr).current, 33);
        expect((await log())!.completedCount, 53);
      },
    );

    test('the old day target is now the count of each time', () async {
      final item = await dhikr('Alhamdulillah', [
        RoutineSlot.afterFajr,
      ], target: 100);
      final fajr = time(RoutineSlot.afterFajr);
      expect(dhikrCounterIn(item, null, fajr), (
        current: 0,
        target: 100,
        own: true,
      ));

      await tracker.addDhikrCount(
        trackerItemId: item.id,
        date: DateTime.now(),
        amount: 40,
        targetCount: 100,
        routineSlot: fajr.key,
        limitToSlot: false,
      );
      expect(dhikrCounterIn(item, await log(), fajr), (
        current: 40,
        target: 100,
        own: true,
      ));
    });
  });

  group('only the picked prayer, or the picked time of it', () {
    late List<TimeSectionItems> sections;
    const prayers = PrayerMinutes.fallback;
    List<RoutineSlot?> shown(AmalViewChoice choice) => [
      for (final s in sectionsForChoice(sections, choice, prayers))
        s.time?.builtin,
    ];

    setUp(() async {
      final ajirni = await dhikr('Ajirni', [
        RoutineSlot.afterFajr,
        RoutineSlot.afterMaghrib,
      ]);
      final tahajjud = await dhikr('Istighfar', [RoutineSlot.tahajjud]);
      final loose = await dhikr('Durood', const []);
      sections = itemsByEveryTime([ajirni, tahajjud, loose], times, prayers);
    });

    test('a prayer shows its own times and no other', () {
      expect(shown(const AmalViewChoice.group(AmalTimeGroup.fajr)), [
        RoutineSlot.tahajjud,
        RoutineSlot.afterFajr,
      ]);
      expect(shown(const AmalViewChoice.group(AmalTimeGroup.maghrib)), [
        RoutineSlot.afterMaghrib,
      ]);
      expect(shown(const AmalViewChoice.group(AmalTimeGroup.anytime)), [null]);
      expect(shown(const AmalViewChoice.all()).length, 4);
    });

    test('a picked time shows only that time', () {
      final key = RoutineSlot.afterFajr.value;
      expect(shown(AmalViewChoice.group(AmalTimeGroup.fajr, timeKey: key)), [
        RoutineSlot.afterFajr,
      ]);
      // A time with nothing in it any more: the whole prayer.
      expect(
        shown(
          AmalViewChoice.group(
            AmalTimeGroup.fajr,
            timeKey: RoutineSlot.duha.value,
          ),
        ),
        [RoutineSlot.tahajjud, RoutineSlot.afterFajr],
      );
    });

    test('chips: the times of the picked prayer', () {
      expect(
        [
          for (final s in sectionsOfGroup(
            sections,
            AmalTimeGroup.fajr,
            prayers,
          ))
            s.key,
        ],
        [RoutineSlot.tahajjud.value, RoutineSlot.afterFajr.value],
      );
      expect(sectionsOfGroup(sections, null, prayers), isEmpty);
    });
  });

  test('a ring fills by its own fraction when one is given', () {
    expect(const AmalGroupProgress(0, 2, fraction: 0.4).fraction, 0.4);
    expect(const AmalGroupProgress(1, 4).fraction, 0.25);
  });

  // A user's own items had no time; after the challenge put some in Fajr
  // and Maghrib, the page opened at a prayer and hers looked gone
  // (2026-12-08). The prayer's view points at them, nothing is mixed in.
  test('a prayer view points at the any-time items', () async {
    final fajr = await dhikr('Three Quls', [RoutineSlot.afterFajr]);
    final own = await dhikr('Durood', const []);
    final own2 = await dhikr('SubhanAllah', const []);
    final sections = itemsByEveryTime(
      [fajr, own, own2],
      times,
      PrayerMinutes.fallback,
    );

    expect(anytimeItemCount(sections), 2);
    const fajrView = AmalViewChoice.group(AmalTimeGroup.fajr);
    expect(showAnytimeMoreHint(fajrView, 2), isTrue);
    expect(
      [
        for (final s in sectionsForChoice(
          sections,
          fajrView,
          PrayerMinutes.fallback,
        ))
          s.time?.builtin,
      ],
      [RoutineSlot.afterFajr],
    );
    expect(showAnytimeMoreHint(const AmalViewChoice.all(), 2), isFalse);
    expect(
      showAnytimeMoreHint(const AmalViewChoice.group(AmalTimeGroup.anytime), 2),
      isFalse,
    );
    expect(showAnytimeMoreHint(fajrView, 0), isFalse);
  });

  testWidgets('the any-time line says how many and opens on a tap', (
    tester,
  ) async {
    var tapped = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('bn'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.fromPreset(AppThemePreset.iamLight),
        home: Scaffold(body: AnytimeMoreHint(count: 14, onTap: () => tapped++)),
      ),
    );
    expect(find.text('যেকোনো সময়ের আরও ১৪টি আছে'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('anytime-more-hint')));
    expect(tapped, 1);
  });
}
