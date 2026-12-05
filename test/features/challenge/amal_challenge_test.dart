import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/amal_challenge_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/domain/amal_challenge.dart';

ChallengePrayerMark _mark(
  String name,
  FardStatus status, {
  JumuahStatus? jumuah,
}) => ChallengePrayerMark(
  prayerName: name,
  fardStatus: jumuah == null ? status.value : FardStatus.notMarked.value,
  isJumuah: jumuah != null,
  jumuahStatus: jumuah?.value ?? JumuahStatus.notMarked.value,
);

Map<String, int> _fullDhikr() => {
  for (final dhikr in niyamahWeek1.dhikr) dhikr.key: dhikr.dayTarget,
};

void main() {
  group('niyamah week 1', () {
    test('runs 6-12 December, 200 istighfar and durood a day', () {
      expect(niyamahWeek1.indexOf(DateTime(2026, 12, 5)), isNull);
      expect(niyamahWeek1.indexOf(DateTime(2026, 12, 6)), 0);
      expect(niyamahWeek1.indexOf(DateTime(2026, 12, 12, 23)), 6);
      expect(niyamahWeek1.indexOf(DateTime(2026, 12, 13)), isNull);
      final byKey = {for (final d in niyamahWeek1.dhikr) d.key: d};
      expect(byKey['astaghfirullah']!.dayTarget, 200);
      expect(byKey['durood_shareef']!.dayTarget, 200);
      expect(byKey['three_quls']!.dayTarget, 6);
      expect(byKey['hasbiyallahu']!.dayTarget, 14);
    });

    test('card shows from 4 days before until a week after', () {
      expect(currentAmalChallenge(DateTime(2026, 12, 1)), isNull);
      expect(currentAmalChallenge(DateTime(2026, 12, 2)), isNotNull);
      expect(currentAmalChallenge(DateTime(2026, 12, 19)), isNotNull);
      expect(currentAmalChallenge(DateTime(2026, 12, 20)), isNull);
    });
  });

  group('challengeDayOf', () {
    final date = DateTime(2026, 12, 7);
    final allPrayed = [
      for (final name in challengePrayerNames) _mark(name, FardStatus.prayed),
    ];

    test('complete with five prayers and every dhikr', () {
      final day = challengeDayOf(
        challenge: niyamahWeek1,
        date: date,
        prayers: allPrayed,
        dhikrCounts: _fullDhikr(),
      );
      expect(day.prayersComplete, isTrue);
      expect(day.complete, isTrue);
      expect(day.partsDone, day.totalParts);
    });

    test('kaza counts, excused and missed do not', () {
      final day = challengeDayOf(
        challenge: niyamahWeek1,
        date: date,
        prayers: [
          _mark('fajr', FardStatus.kaza),
          _mark('dhuhr', FardStatus.excused),
          _mark('asr', FardStatus.prayed),
          _mark('maghrib', FardStatus.prayed),
          _mark('isha', FardStatus.missed),
        ],
        dhikrCounts: _fullDhikr(),
      );
      expect(day.prayersDone, 3);
      expect(day.prayerMarks['dhuhr']!.counts, isFalse);
      expect(day.prayerMarks['isha']!.fardStatus, FardStatus.missed.value);
      expect(day.prayerMarks['fajr']!.counts, isTrue);
      expect(day.complete, isFalse);
    });

    test("Jumu'ah or Dhuhr instead counts on Friday", () {
      final day = challengeDayOf(
        challenge: niyamahWeek1,
        date: DateTime(2026, 12, 11),
        prayers: [
          for (final name in challengePrayerNames)
            name == 'dhuhr'
                ? _mark(
                    name,
                    FardStatus.notMarked,
                    jumuah: JumuahStatus.prayedJumuah,
                  )
                : _mark(name, FardStatus.prayed),
        ],
        dhikrCounts: _fullDhikr(),
      );
      expect(day.complete, isTrue);
    });

    test('a dhikr short of its day target leaves the day open', () {
      final counts = _fullDhikr()..['astaghfirullah'] = 199;
      final day = challengeDayOf(
        challenge: niyamahWeek1,
        date: date,
        prayers: allPrayed,
        dhikrCounts: counts,
      );
      expect(day.complete, isFalse);
      expect(day.partsDone, day.totalParts - 1);
    });

    test('more than the target is fine', () {
      final counts = _fullDhikr()..['durood_shareef'] = 1000;
      final day = challengeDayOf(
        challenge: niyamahWeek1,
        date: date,
        prayers: allPrayed,
        dhikrCounts: counts,
      );
      expect(day.complete, isTrue);
    });
  });

  group('challengeSlotTargets', () {
    final istighfar = niyamahWeek1.dhikr.firstWhere(
      (d) => d.key == 'astaghfirullah',
    );
    const five = [
      'after_fajr',
      'after_dhuhr',
      'after_asr',
      'after_maghrib',
      'after_isha',
    ];

    test('no times before: 100 a day becomes 40 after each prayer', () {
      final (perTime, slots) = challengeSlotTargets(
        dhikr: istighfar,
        keysBefore: const [],
        metadataJson: null,
        targetValue: 100,
      );
      expect(perTime, 40);
      expect(slots.keys, five);
      expect(slots.values.every((v) => v == 40), isTrue);
    });

    test('no times before: 300 a day is kept, 60 each', () {
      final (perTime, slots) = challengeSlotTargets(
        dhikr: istighfar,
        keysBefore: const [],
        metadataJson: null,
        targetValue: 300,
      );
      expect(perTime, 60);
      expect(slots.values.every((v) => v == 60), isTrue);
    });

    test('existing times keep higher counts, new times get 40', () {
      final (perTime, slots) = challengeSlotTargets(
        dhikr: istighfar,
        keysBefore: const ['after_fajr', 'before_sleep'],
        metadataJson: jsonEncode({
          'per_time_target': 33,
          'slot_targets': {'after_fajr': 100, 'before_sleep': 33},
        }),
        targetValue: 133,
      );
      expect(perTime, 40);
      expect(slots['after_fajr'], 100);
      expect(slots['before_sleep'], 40);
      expect(slots['after_isha'], 40);
      expect(slots.length, 6);
    });
  });
}
