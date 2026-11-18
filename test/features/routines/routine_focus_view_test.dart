import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/day_plan.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/routines/presentation/models/routine_item_progress.dart';
import 'package:islamic_amal_tracker_v2/src/features/routines/presentation/widgets/routine_helpers.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// The routine page shows one time at a time (2026-11-14): which time, which
/// items (by kind, open first) and how a drag inside part of a time is saved.
void main() {
  group('picking the time', () {
    PlannedBlock block(String id, int start, int end, {bool carried = false}) =>
        PlannedBlock(
          rule: PlanBlockRule(
            id: id,
            title: id,
            category: 'worship',
            start: const PlanTimePoint(anchor: PlanAnchor.fajr, minutes: 0),
            end: const PlanTimePoint(anchor: PlanAnchor.sunrise, minutes: 0),
            repeat: const PlanRepeat(),
          ),
          span: PlanBlockSpan(start, end),
          statusDay: DateTime(2026, 11, 14),
          overlappingPrayers: const [],
          carriedOver: carried,
        );

    final night = block('isha', 0, 60, carried: true);
    final fajr = block('fajr', 300, 360);
    final dhuhr = block('dhuhr', 740, 900);
    final isha = block('isha', 1200, 1500);
    final plan = DayPlan(
      day: DateTime(2026, 11, 14),
      prayers: const [],
      blocks: [night, fajr, dhuhr, isha],
    );

    test('follows the clock: running, else next, else the last', () {
      expect(routineAutoBlock(plan, 750), same(dhuhr));
      expect(routineAutoBlock(plan, 400), same(dhuhr));
      expect(routineAutoBlock(plan, 30), same(night));
      expect(routineAutoBlock(plan, 1600), same(isha));
      // Another day: its first own time, not last night's.
      expect(routineAutoBlock(plan, null), same(fajr));
    });

    test('a picked chip wins; whole day shows no single time', () {
      expect(routineShownBlock(plan, 'fajr', 750), same(fajr));
      expect(routineShownBlock(plan, 'isha@prev', 750), same(night));
      expect(routineShownBlock(plan, 'isha', 750), same(isha));
      expect(routineShownBlock(plan, routineWholeDayChipId, 750), isNull);
      // A chip of a time that is gone falls back to the clock.
      expect(routineShownBlock(plan, 'gone', 750), same(dhuhr));
      expect(routineChipId(night), isNot(routineChipId(isha)));
    });

    // Routine review #5 (2026-11-18): Home's card, the chips and the
    // timeline pick the same block.
    test("Home's request: the running block of the rule, else tonight's", () {
      // 00:20, last night's isha time is running: that one.
      expect(routineFocusBlock(plan, 'isha', 20), same(night));
      // In the day: tonight's.
      expect(routineFocusBlock(plan, 'isha', 750), same(isha));
      expect(routineFocusBlock(plan, 'fajr', 750), same(fajr));
      expect(routineFocusBlock(plan, 'isha', null), same(isha));
      expect(routineFocusBlock(plan, 'gone', 750), isNull);
    });
  });

  test('a drag inside part of a time keeps the rest in place', () {
    final all = ['a', 'b', 'c', 'd', 'e'];
    // Only b, d and e on screen (one kind, or the open ones); e to the top.
    expect(reorderWithinSubset(all, ['b', 'd', 'e'], 2, 0), [
      'a',
      'e',
      'c',
      'b',
      'd',
    ]);
    // The whole list on screen: an ordinary move.
    expect(reorderWithinSubset(all, all, 0, 4), ['b', 'c', 'd', 'e', 'a']);
  });

  group('items of one time', () {
    late AppDatabase database;

    setUp(() async {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      await database.seedInitialData();
    });

    tearDown(() async {
      await database.close();
    });

    Future<TrackerItem> item(
      TrackerSection section,
      String title, {
      bool dua = false,
    }) async {
      final tracker = buildTestTrackerRepository(database: database);
      final category = (await tracker.getCategories(section)).first;
      final id = await tracker.createTrackerItem(
        section: section,
        categoryId: category.id,
        title: title,
        trackerType: section == TrackerSection.dhikr
            ? TrackerType.counter
            : TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
        metadataJson: dua ? jsonEncode({'source': 'dua', 'duaId': 'd1'}) : null,
      );
      return (database.select(
        database.trackerItems,
      )..where((row) => row.id.equals(id))).getSingle();
    }

    RoutineItemProgress entry(TrackerItem item, {bool done = false}) =>
        RoutineItemProgress(
          item: item,
          progress: done ? 1 : 0,
          isComplete: done,
        );

    test('kinds: dua from the dua book, dhikr, reading, else amal', () async {
      expect(
        routineItemCategory(await item(TrackerSection.dailyAmal, 'Sadaqah')),
        RoutineItemCategory.amal,
      );
      expect(
        routineItemCategory(
          await item(TrackerSection.dailyAmal, 'Dua', dua: true),
        ),
        RoutineItemCategory.dua,
      );
      expect(
        routineItemCategory(await item(TrackerSection.dhikr, 'Tasbih')),
        RoutineItemCategory.dhikr,
      );
      expect(
        routineItemCategory(await item(TrackerSection.reading, 'Mulk')),
        RoutineItemCategory.reading,
      );
    });

    test('open items first, done ones folded until asked', () async {
      final amalDone = entry(
        await item(TrackerSection.dailyAmal, 'A'),
        done: true,
      );
      final dhikrOpen = entry(await item(TrackerSection.dhikr, 'B'));
      final duaOpen = entry(
        await item(TrackerSection.dailyAmal, 'C', dua: true),
      );
      final items = [amalDone, dhikrOpen, duaOpen];

      final folded = routineFocusedItems(items);
      expect(folded.shown, [dhikrOpen, duaOpen]);
      expect(folded.folded, [amalDone]);

      final unfolded = routineFocusedItems(items, showDone: true);
      expect(unfolded.shown, items);
      expect(unfolded.folded, isEmpty);

      // One kind only.
      final duas = routineFocusedItems(
        items,
        filter: RoutineItemCategory.dua,
      );
      expect(duas.shown, [duaOpen]);
      expect(duas.folded, isEmpty);

      // All done: everything shows, nothing folds.
      final allDone = routineFocusedItems(
        items,
        filter: RoutineItemCategory.amal,
      );
      expect(allDone.shown, [amalDone]);
      expect(allDone.folded, isEmpty);
    });

    // Routine review #8 (2026-11-18).
    test('"all done" only when the whole time is', () async {
      final l10n = lookupAppLocalizations(const Locale('bn'));
      final duaDone = entry(
        await item(TrackerSection.dailyAmal, 'D', dua: true),
        done: true,
      );
      final amalOpen = entry(await item(TrackerSection.dailyAmal, 'E'));

      // Duas picked, all read, an amal left: the duas are done, not all.
      expect(
        routineDoneText(
          l10n,
          timeDone: false,
          shown: [duaDone],
          filter: RoutineItemCategory.dua,
        ),
        l10n.routineKindAllDone(l10n.dua),
      );
      expect(
        routineDoneText(l10n, timeDone: false, shown: [duaDone, amalOpen]),
        isNull,
      );
      expect(
        routineDoneText(
          l10n,
          timeDone: true,
          shown: [duaDone],
          filter: RoutineItemCategory.dua,
        ),
        l10n.routineTimeAllDone,
      );
    });
  });
}
