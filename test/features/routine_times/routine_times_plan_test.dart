import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/block_reminder_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/day_plan.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/presentation/planner_visuals.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/domain/routine_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/presentation/sleep_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/daily_amal/models/amal_time_group.dart';

/// Routine times plan step 4 (2026-11-19): Tahajjud in the night's last
/// third, the new Duha time, the user's own sleep time.
void main() {
  // Fajr 05:00, sunrise 06:15, Dhuhr 13:00, Maghrib 18:00.
  const prayers = PrayerMinutes.fallback;

  PrayerMinutes day({required int fajr, required int maghrib}) => PrayerMinutes(
    fajr: fajr,
    sunrise: fajr + 75,
    dhuhr: 12 * 60,
    asr: 15 * 60 + 30,
    maghrib: maghrib,
    isha: maghrib + 80,
  );

  PlanBlockRule row(
    RoutineSlot slot, {
    required PlanTimePoint start,
    required PlanTimePoint end,
  }) => PlanBlockRule(
    id: 'row-${slot.value}',
    title: slot.value,
    category: 'ibadah',
    start: start,
    end: end,
    repeat: const PlanRepeat(),
    builtinKey: slot.value,
  );

  RoutineTime timeOf(List<RoutineTime> times, RoutineSlot slot) =>
      times.firstWhere((time) => time.builtin == slot);

  group('Tahajjud: the night\'s last third', () {
    test('a third of Maghrib to Fajr, rounded to 5 minutes', () {
      expect(prayers.nightLastThirdBeforeFajr, 220);
      expect(
        prayers.minuteOf(PlanTimePoint.nightLastThird),
        80,
        reason: '01:20',
      );
      // Dhaka winter (Maghrib 17:15, Fajr 05:05): about 4 hours.
      expect(
        day(fajr: 5 * 60 + 5, maghrib: 17 * 60 + 15).nightLastThirdBeforeFajr,
        235,
      );
      // Dhaka summer (Maghrib 18:50, Fajr 03:45): 3 hours.
      expect(
        day(fajr: 3 * 60 + 45, maghrib: 18 * 60 + 50).nightLastThirdBeforeFajr,
        180,
      );
    });

    test('the default window: last third to 10 minutes before Fajr', () {
      final tahajjud = timeOf(
        resolveRoutineTimes(const []),
        RoutineSlot.tahajjud,
      );
      expect(tahajjud.start, PlanTimePoint.nightLastThird);
      final span = resolvePlanBlockSpan(
        start: tahajjud.start,
        end: tahajjud.end,
        today: prayers,
        tomorrow: prayers,
      );
      expect(span, const PlanBlockSpan(80, 290));
    });

    test('a row at the old default (Fajr -60) follows the last third', () {
      final times = resolveRoutineTimes([
        row(
          RoutineSlot.tahajjud,
          start: const PlanTimePoint(anchor: PlanAnchor.fajr, minutes: -60),
          end: const PlanTimePoint(anchor: PlanAnchor.fajr, minutes: -10),
        ),
      ]);
      final tahajjud = timeOf(times, RoutineSlot.tahajjud);
      expect(tahajjud.start, PlanTimePoint.nightLastThird);
      expect(tahajjud.pinned, isTrue);
      expect(tahajjud.isChanged, isFalse);
    });

    test('a time the user moved stays where it is', () {
      const moved = PlanTimePoint(anchor: PlanAnchor.fajr, minutes: -90);
      final tahajjud = timeOf(
        resolveRoutineTimes([
          row(
            RoutineSlot.tahajjud,
            start: moved,
            end: const PlanTimePoint(anchor: PlanAnchor.fajr, minutes: -10),
          ),
        ]),
        RoutineSlot.tahajjud,
      );
      expect(tahajjud.start, moved);
      expect(tahajjud.isChanged, isTrue);
    });

    test('label, and a reminder at its start rings before Fajr', () {
      final bn = lookupAppLocalizations(const Locale('bn'));
      expect(
        plannerPointLabel(bn, PlanTimePoint.nightLastThird),
        bn.plannerNightLastThird,
      );
      expect(
        blockReminderAt(PlanTimePoint.nightLastThird, 0),
        const BlockReminderTime(PlanAnchor.fajr, -220),
      );
      expect(
        blockReminderLead(
          PlanTimePoint.nightLastThird,
          const BlockReminderTime(PlanAnchor.fajr, -230),
        ),
        10,
      );
    });
  });

  group('Duha', () {
    test('20 minutes after sunrise to 15 minutes before Dhuhr', () {
      final duha = timeOf(resolveRoutineTimes(const []), RoutineSlot.duha);
      expect(duha.key.value, 'duha');
      expect(RoutineSlot.fromValue('duha'), RoutineSlot.duha);
      final span = resolvePlanBlockSpan(
        start: duha.start,
        end: duha.end,
        today: prayers,
        tomorrow: prayers,
      );
      expect(span, const PlanBlockSpan(6 * 60 + 35, 12 * 60 + 45));
      expect(duha.groupOn(prayers), AmalTimeGroup.fajr);
      expect(AmalTimeGroup.fajr.slots, contains(RoutineSlot.duha));
    });

    test('in day order after "After Fajr"', () {
      final slots = [
        for (final time in resolveRoutineTimes(const [])) time.builtin,
      ];
      expect(
        slots.indexOf(RoutineSlot.duha),
        slots.indexOf(RoutineSlot.afterFajr) + 1,
      );
    });
  });

  group('sleep time', () {
    test('asked while "Before sleep" is at 10 pm', () {
      final defaults = resolveRoutineTimes(const []);
      expect(beforeSleepAtDefault(defaults), isTrue);
      expect(chosenSleepMinute(defaults), isNull);
    });

    test('a chosen bedtime: the 30 minutes before it', () {
      final times = resolveRoutineTimes([
        row(
          RoutineSlot.beforeSleep,
          start: const PlanTimePoint(
            anchor: PlanAnchor.fixed,
            minutes: 23 * 60,
          ),
          end: const PlanTimePoint(
            anchor: PlanAnchor.fixed,
            minutes: 23 * 60 + 30,
          ),
        ),
      ]);
      expect(beforeSleepAtDefault(times), isFalse);
      expect(chosenSleepMinute(times), 23 * 60 + 30);
    });

    test('an own sleep time already moves it: not asked', () {
      final times = resolveRoutineTimes([
        const PlanBlockRule(
          id: 'sleep',
          title: 'Sleep',
          category: 'sleep',
          start: PlanTimePoint(anchor: PlanAnchor.fixed, minutes: 0),
          end: PlanTimePoint(anchor: PlanAnchor.fajr, minutes: -15),
          repeat: PlanRepeat(),
        ),
      ]);
      expect(beforeSleepAtDefault(times), isFalse);
      expect(chosenSleepMinute(times), isNull);
    });
  });
}
