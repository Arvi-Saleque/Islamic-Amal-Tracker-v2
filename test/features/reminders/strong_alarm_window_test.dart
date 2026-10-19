import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_schedule_time_resolver.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Strong alarms are scheduled for the next 7 days only; native code adds
/// the same time one week later whenever one fires. Daily and weekly rules
/// must both start with exactly the occurrences inside that window.
void main() {
  tz_data.initializeTimeZones();
  final dhaka = tz.getLocation('Asia/Dhaka');

  List<(int, int, int)> days(List<tz.TZDateTime> list) =>
      list.map((d) => (d.month, d.day, d.hour)).toList();

  List<tz.TZDateTime> window(
    tz.TZDateTime now, {
    Set<int> weekdays = const {},
    int hour = 9,
  }) => nextFixedReminderOccurrencesWithinDays(
    location: dhaka,
    now: now,
    hour: hour,
    minute: 0,
    weekdays: weekdays,
    days: 7,
  );

  test('daily, time already passed today: the next 7 days', () {
    // Tuesday 20 Oct 2026, 10:00.
    final result = window(tz.TZDateTime(dhaka, 2026, 10, 20, 10));
    expect(days(result), [
      (10, 21, 9),
      (10, 22, 9),
      (10, 23, 9),
      (10, 24, 9),
      (10, 25, 9),
      (10, 26, 9),
      (10, 27, 9),
    ]);
  });

  test('daily, time still ahead today: today and the 6 days after', () {
    final result = window(tz.TZDateTime(dhaka, 2026, 10, 20, 8));
    expect(result, hasLength(7));
    expect(days(result).first, (10, 20, 9));
    expect(days(result).last, (10, 26, 9));
  });

  test('weekly: only the occurrence inside the window', () {
    final result = window(
      tz.TZDateTime(dhaka, 2026, 10, 20, 10),
      weekdays: const {DateTime.friday},
    );
    expect(days(result), [(10, 23, 9)]);
  });

  test('weekly on its own day before the time: today only', () {
    // Friday 23 Oct 2026, 08:00; next Friday 09:00 is past the window.
    final result = window(
      tz.TZDateTime(dhaka, 2026, 10, 23, 8),
      weekdays: const {DateTime.friday},
    );
    expect(days(result), [(10, 23, 9)]);
  });

  test('two weekdays: one occurrence each', () {
    final result = window(
      tz.TZDateTime(dhaka, 2026, 10, 20, 10),
      weekdays: const {DateTime.monday, DateTime.thursday},
    );
    expect(days(result), [(10, 22, 9), (10, 26, 9)]);
  });

  test('no window, no occurrences', () {
    expect(
      nextFixedReminderOccurrencesWithinDays(
        location: dhaka,
        now: tz.TZDateTime(dhaka, 2026, 10, 20, 10),
        hour: 9,
        minute: 0,
        weekdays: const {},
        days: 0,
      ),
      isEmpty,
    );
  });
}
