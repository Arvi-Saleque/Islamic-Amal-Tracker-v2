import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/day_planner/domain/plan_block_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/daily_amal/models/amal_time_group.dart';

const _prayers = PrayerMinutes(
  fajr: 290,
  sunrise: 365,
  dhuhr: 706,
  asr: 954,
  maghrib: 1041,
  isha: 1116,
);

void main() {
  test('every routine time belongs to exactly one sun-path group', () {
    for (final slot in RoutineSlot.values) {
      final group = AmalTimeGroup.ofSlot(slot);
      expect(group.slots, contains(slot), reason: slot.value);
      expect(
        AmalTimeGroup.values.where((g) => g.slots.contains(slot)),
        hasLength(1),
      );
    }
    expect(AmalTimeGroup.anytime.slots, isEmpty);
  });

  test('an amal counts under its first routine time, or any time', () {
    expect(amalTimeGroupOf(null), AmalTimeGroup.anytime);
    expect(amalTimeGroupOf(''), AmalTimeGroup.anytime);
    expect(amalTimeGroupOf('after_isha,after_fajr'), AmalTimeGroup.isha);
    expect(amalTimeGroupOf('tahajjud'), AmalTimeGroup.fajr);
    expect(amalTimeGroupOf('friday'), AmalTimeGroup.dhuhr);
    expect(amalTimeGroupOf('morning'), AmalTimeGroup.anytime);
  });

  test('the time of day picks the prayer whose time it is', () {
    expect(amalTimeGroupAt(30, _prayers), AmalTimeGroup.fajr);
    expect(amalTimeGroupAt(600, _prayers), AmalTimeGroup.fajr);
    expect(amalTimeGroupAt(706, _prayers), AmalTimeGroup.dhuhr);
    expect(amalTimeGroupAt(1000, _prayers), AmalTimeGroup.asr);
    expect(amalTimeGroupAt(1050, _prayers), AmalTimeGroup.maghrib);
    expect(amalTimeGroupAt(1200, _prayers), AmalTimeGroup.isha);
  });

  test('the sun moves along the arc between Fajr and Isha', () {
    expect(amalSunPosition(200, _prayers), isNull);
    expect(amalSunPosition(290, _prayers), 0);
    expect(amalSunPosition(706, _prayers), 0.5);
    expect(amalSunPosition(954, _prayers), 0.75);
    final halfway = amalSunPosition((954 + 1041) ~/ 2, _prayers)!;
    expect(halfway, greaterThan(0.75));
    expect(halfway, lessThan(0.9));
    expect(amalSunPosition(1116, _prayers), isNull);
  });

  test('group progress', () {
    expect(const AmalGroupProgress(0, 0).fraction, 0);
    expect(const AmalGroupProgress(1, 4).fraction, 0.25);
  });
}
