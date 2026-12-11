import 'dart:ui' show Locale;

import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/day_plan.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_gender.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_window_resolver.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_message_text.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/domain/routine_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/routine_times_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/dhikr/utils/dhikr_tap_target.dart';

/// The owner's report of 2026-12-11 (a Friday): the Dhuhr reminder said
/// "যোহরের নামাজ", the Tahajjud time differed between the prayer card and
/// the full list, and an "After Dhuhr" dhikr was closed while the Dhuhr
/// waqt still ran.
void main() {
  final bn = lookupAppLocalizations(const Locale('bn'));
  final friday = DateTime(2026, 12, 11, 12, 29);
  final thursday = DateTime(2026, 12, 10, 12, 29);

  group('Jumu\'ah on Friday', () {
    test('a brother always, a sister never, otherwise the switch', () {
      expect(jumuahActiveFor(PrayerGender.male, trackingSetting: false), true);
      expect(
        jumuahActiveFor(PrayerGender.female, trackingSetting: true),
        false,
      );
      expect(jumuahActiveFor(null, trackingSetting: true), true);
      expect(jumuahActiveFor(null, trackingSetting: false), false);
      expect(isJumuahOn(friday, jumuahActive: true), true);
      expect(isJumuahOn(thursday, jumuahActive: true), false);
    });

    test('the Dhuhr reminder is titled Jumu\'ah for a brother on Friday', () {
      expect(
        coreReminderTitle(
          bn,
          'core_reminder_dhuhr',
          notifyAt: friday,
          gender: PrayerGender.male,
        ),
        'জুমুআর নামাজ',
      );
      expect(
        coreReminderBody(
          bn,
          'core_reminder_dhuhr',
          notifyAt: friday,
          gender: PrayerGender.male,
        ),
        bn.coreReminderJumuahBody,
      );
      // Not answered, with the switch on: Jumu'ah too.
      expect(
        coreReminderTitle(
          bn,
          'core_reminder_dhuhr',
          notifyAt: friday,
          jumuahSwitch: true,
        ),
        'জুমুআর নামাজ',
      );
    });

    test('Thursday, a sister, or another prayer: no change', () {
      expect(
        coreReminderTitle(
          bn,
          'core_reminder_dhuhr',
          notifyAt: thursday,
          gender: PrayerGender.male,
        ),
        isNull,
      );
      expect(
        coreReminderTitle(
          bn,
          'core_reminder_dhuhr',
          notifyAt: friday,
          gender: PrayerGender.female,
        ),
        isNull,
      );
      expect(
        coreReminderTitle(
          bn,
          'core_reminder_asr',
          notifyAt: friday,
          gender: PrayerGender.male,
        ),
        isNull,
      );
    });
  });

  group('one waqt everywhere', () {
    const resolver = PrayerWindowResolver();
    DailyPrayerTimes khulna(DateTime date, int fajrMinute, int maghribMinute) =>
        DailyPrayerTimes(
          date: date,
          fajr: TimeOfDay(hour: 5, minute: fajrMinute),
          sunrise: const TimeOfDay(hour: 6, minute: 30),
          dhuhr: const TimeOfDay(hour: 11, minute: 58),
          asr: const TimeOfDay(hour: 15, minute: 42),
          maghrib: TimeOfDay(hour: 17, minute: maghribMinute),
          isha: const TimeOfDay(hour: 18, minute: 39),
          timezone: '',
          methodName: 'Test',
        );
    final dec10 = khulna(DateTime(2026, 12, 10), 13, 22);
    final dec11 = khulna(DateTime(2026, 12, 11), 14, 22);
    final dec9 = khulna(DateTime(2026, 12, 9), 13, 22);

    test('last night\'s Tahajjud starts where it started last evening', () {
      final evening = resolver
          .resolveWindows(dec10, dec11, dec9)
          .lastWhere((w) => w.type == PrayerWindowType.tahajjudNight);
      final morning = resolver
          .resolveWindows(dec11, null, dec10)
          .firstWhere((w) => w.type == PrayerWindowType.tahajjudNight);
      expect(morning.startTime, evening.startTime);
      expect(morning.endTime, evening.endTime);
      // Not 12:00 AM.
      expect(morning.startTime.isBefore(DateTime(2026, 12, 11)), true);
    });

    test('the list shows the night that runs now, else tonight\'s', () {
      final tonight = resolver
          .resolveWindows(dec10, dec11, dec9)
          .lastWhere((w) => w.type == PrayerWindowType.tahajjudNight);
      // 11:24 PM on Dec 10 (the owner's screenshot): tonight's window, the
      // same one the prayer card shows.
      final at2324 = DateTime(2026, 12, 10, 23, 24);
      expect(
        resolver.nightWindowFor(dec10, at2324, dec11, dec9).startTime,
        tonight.startTime,
      );
      expect(
        resolver.resolveCurrentWindow(dec10, at2324, dec11, dec9)!.type,
        PrayerWindowType.tahajjudNight,
      );
      // 3 AM on Dec 11: last night's part, still running.
      final at3 = DateTime(2026, 12, 11, 3);
      expect(
        resolver.nightWindowFor(dec11, at3, null, dec10).startTime,
        tonight.startTime,
      );
    });

    test('a fard prayer shows its whole waqt (as the reminders count it)', () {
      final windows = resolver.resolveWindows(dec10, dec11);
      PrayerWindow of(PrayerWindowType type) =>
          windows.singleWhere((w) => w.type == type);
      final deadlines = resolver.resolveFardDeadlines(dec10, dec11);
      for (final type in [
        PrayerWindowType.fajr,
        PrayerWindowType.dhuhr,
        PrayerWindowType.asr,
        PrayerWindowType.maghrib,
        PrayerWindowType.isha,
      ]) {
        expect(of(type).shownEnd, deadlines[type.name], reason: type.name);
      }
      // Nafl and forbidden windows keep their own end.
      expect(
        of(PrayerWindowType.ishraq).shownEnd,
        of(PrayerWindowType.ishraq).endTime,
      );
    });
  });

  group('an "after a prayer" dhikr counts through that waqt', () {
    const prayers = PrayerMinutes(
      fajr: 5 * 60 + 14,
      sunrise: 6 * 60 + 30,
      dhuhr: 11 * 60 + 58,
      asr: 15 * 60 + 42,
      maghrib: 17 * 60 + 22,
      isha: 18 * 60 + 39,
    );

    RoutineDayView viewOf(DateTime date, {PrayerMinutes? withPrayers}) {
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
          yesterday: prayers,
          today: prayers,
          tomorrow: prayers,
        ),
        timesByRuleId: byId,
        estimated: false,
        timezone: '',
        prayers: withPrayers,
      );
    }

    final afterDhuhr = RoutineTimeKey.builtin(RoutineSlot.afterDhuhr);
    final afterFajr = RoutineTimeKey.builtin(RoutineSlot.afterFajr);
    final afterIsha = RoutineTimeKey.builtin(RoutineSlot.afterIsha);
    final duha = RoutineTimeKey.builtin(RoutineSlot.duha);
    final fridayDay = DateTime(2026, 12, 11);

    test('before: Friday\'s After Dhuhr opened only at 12:58', () {
      final span = dhikrTimeSpan(viewOf(fridayDay), afterDhuhr)!;
      expect(span.start, prayers.dhuhr + 60);
    });

    test('now: still opens after Jumu\'ah, stays open until Asr', () {
      final view = viewOf(fridayDay, withPrayers: prayers);
      final span = dhikrTimeSpan(view, afterDhuhr)!;
      expect(span.start, prayers.dhuhr + 60);
      expect(span.end, prayers.asr);
      // 1:42 PM, the owner's screenshot: open.
      expect(span.contains(13 * 60 + 42), true);
      // 12:29 PM: Jumu'ah still running, not open yet.
      expect(span.contains(12 * 60 + 29), false);
      expect(span.contains(prayers.asr), false);
    });

    test('Fajr until sunrise, Isha until midnight, Duha unchanged', () {
      final view = viewOf(DateTime(2026, 12, 10), withPrayers: prayers);
      final fajrSpan = dhikrTimeSpan(view, afterFajr)!;
      expect(
        (fajrSpan.start, fajrSpan.end),
        (prayers.fajr + 20, prayers.sunrise),
      );
      final ishaSpan = dhikrTimeSpan(view, afterIsha)!;
      expect(ishaSpan.start, prayers.isha + 20);
      expect(ishaSpan.end, 1440);
      expect(
        dhikrTimeSpan(view, duha),
        dhikrTimeSpan(viewOf(DateTime(2026, 12, 10)), duha),
      );
    });

    test('the challenge\'s After Fajr and After Maghrib are unchanged', () {
      final day = DateTime(2026, 12, 10);
      final afterMaghrib = RoutineTimeKey.builtin(RoutineSlot.afterMaghrib);
      for (final key in [afterFajr, afterMaghrib]) {
        expect(
          dhikrTimeSpan(viewOf(day, withPrayers: prayers), key),
          dhikrTimeSpan(viewOf(day), key),
          reason: key.value,
        );
      }
    });
  });
}
