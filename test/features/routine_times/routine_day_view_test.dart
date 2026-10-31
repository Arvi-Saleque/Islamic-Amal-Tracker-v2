import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/day_plan.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/presentation/providers/day_planner_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/domain/routine_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/routine_times_providers.dart';

const _ownId = '3f2a9c1e-5b7d-4e8a-9c21-7d4e5f6a8b90';

void main() {
  final friday = DateTime(2026, 10, 30);

  ProviderContainer container(List<RoutineTime> times) {
    final c = ProviderContainer(
      overrides: [
        visibleRoutineTimesProvider.overrideWith((ref) async => times),
        plannerPrayerDayProvider.overrideWith(
          (ref, day) async => const PlannerPrayerDay(
            minutes: PrayerMinutes.fallback,
            estimated: true,
            timezone: '',
          ),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  List<RoutineTime> timesWithOwn() {
    final all = resolveRoutineTimes(const [
      PlanBlockRule(
        id: _ownId,
        remoteId: _ownId,
        title: 'Math',
        category: 'study',
        start: PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 8 * 60),
        end: PlanTimePoint(anchor: PlanAnchor.dhuhr, minutes: 0),
        repeat: PlanRepeat(),
      ),
    ]);
    return visibleRoutineTimes(all, {
      for (final time in all)
        if (time.builtin == RoutineSlot.afterFajr ||
            time.builtin == RoutineSlot.afterDhuhr ||
            time.builtin == RoutineSlot.friday)
          time.key,
    });
  }

  test('one day: prayers, built-in times and own times in order', () async {
    final view = await container(
      timesWithOwn(),
    ).read(routineDayViewProvider(friday).future);

    expect(view.estimated, isTrue);
    expect(view.plan.prayers.map((p) => p.prayer), contains('jumuah'));
    final names = [
      for (final block in view.plan.blocks)
        view.timeOf(block)!.builtin?.value ?? view.timeOf(block)!.title,
    ];
    expect(names, ['after_fajr', 'friday', 'Math', 'after_dhuhr']);

    final dhuhr = view.plan.blocks.last;
    expect(dhuhr.rule.id, 'builtin:after_dhuhr@friday');
    expect(dhuhr.span.start, 13 * 60 + 60, reason: 'after Jumuah');
    expect(dhuhr.overlappingPrayers, isEmpty);
  });

  test('a time not on the day is not laid out', () async {
    final thursday = DateTime(2026, 10, 29);
    final view = await container(
      timesWithOwn(),
    ).read(routineDayViewProvider(thursday).future);
    final keys = [
      for (final block in view.plan.blocks) view.timeOf(block)!.key.value,
    ];
    expect(keys, ['after_fajr', 'time:$_ownId', 'after_dhuhr']);
  });

  test('block titles: built-in from the translations, own as typed', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    final times = timesWithOwn();
    final fajr = times.firstWhere((t) => t.builtin == RoutineSlot.afterFajr);
    expect(
      routineBlockTitle(l10n, fajr.toPlanRules().single),
      l10n.routineSlotAfterFajr,
    );
    expect(routineBlockTitle(l10n, times.last.toPlanRules().single), 'Math');
  });
}
