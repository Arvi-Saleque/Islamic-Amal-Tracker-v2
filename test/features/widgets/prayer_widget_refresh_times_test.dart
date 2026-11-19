import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/services/home_widget_update_service.dart';

void main() {
  // Empty timezone: wall-clock times on the device clock.
  final times = DailyPrayerTimes(
    date: DateTime(2026, 10, 14),
    fajr: const TimeOfDay(hour: 4, minute: 40),
    sunrise: const TimeOfDay(hour: 5, minute: 55),
    dhuhr: const TimeOfDay(hour: 11, minute: 50),
    asr: const TimeOfDay(hour: 15, minute: 50),
    maghrib: const TimeOfDay(hour: 17, minute: 37),
    isha: const TimeOfDay(hour: 18, minute: 52),
    timezone: '',
    methodName: 'Karachi',
  );
  final maghrib = DateTime(2026, 10, 14, 17, 37);
  final midnight = DateTime(2026, 10, 15);

  List<int> at(DateTime now) =>
      prayerWidgetTransitionTimesMillis(times, null, now);

  test('a window start only seconds away is still refreshed', () {
    for (final seconds in [1, 10, 29, 30, 31]) {
      expect(
        at(maghrib.subtract(Duration(seconds: seconds))),
        contains(maghrib.millisecondsSinceEpoch),
        reason: '${seconds}s before Maghrib',
      );
    }
  });

  test('a moment that has arrived is not scheduled again', () {
    final transitions = at(maghrib);
    expect(transitions, isNot(contains(maghrib.millisecondsSinceEpoch)));
    expect(transitions, isNotEmpty);
    expect(
      transitions.every((t) => t > maghrib.millisecondsSinceEpoch),
      isTrue,
    );
  });

  test('sorted, unique and ending at the next midnight', () {
    final transitions = at(DateTime(2026, 10, 14, 0, 1));
    expect(transitions, [...transitions]..sort());
    expect(transitions.toSet().length, transitions.length);
    expect(transitions.last, midnight.millisecondsSinceEpoch);
  });
}
