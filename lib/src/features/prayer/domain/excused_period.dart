import '../../../core/utils/app_date_utils.dart';

/// Synced app setting: the first day ("yyyy-MM-dd") of a sister's excused
/// days (haiz / nifas) while the profile switch is on; absent when off.
const prayerExcusedPeriodSettingKey = 'prayer.excused_period_start';

/// The switch turns itself off after this many days (user's choice,
/// 2026-11-18), so a forgotten switch does not silence the reminders for
/// good.
const excusedPeriodDays = 10;

String excusedPeriodDayValue(DateTime day) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${day.year}-${two(day.month)}-${two(day.day)}';
}

DateTime? parseExcusedPeriodStart(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  final parsed = DateTime.tryParse(raw);
  return parsed == null ? null : AppDateUtils.dateOnly(parsed);
}

/// The last day the switch covers (the start is day one).
DateTime excusedPeriodLastDay(DateTime start) =>
    AppDateUtils.addCalendarDays(start, excusedPeriodDays - 1);

/// Whether [day] is one of the excused days that start on [start].
bool excusedPeriodCovers(DateTime start, DateTime day) {
  final date = AppDateUtils.dateOnly(day);
  return !date.isBefore(start) && !date.isAfter(excusedPeriodLastDay(start));
}

/// Days left including today (0 once over).
int excusedPeriodDaysLeft(DateTime start, DateTime today) {
  final last = excusedPeriodLastDay(start);
  final date = AppDateUtils.dateOnly(today);
  if (date.isAfter(last)) return 0;
  return last.difference(date).inDays + 1;
}
