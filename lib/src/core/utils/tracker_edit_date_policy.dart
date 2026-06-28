import 'app_date_utils.dart';

class TrackerEditDatePolicy {
  const TrackerEditDatePolicy._();

  static const int editableDayCount = 7;

  static DateTime earliestEditableDate(DateTime now) {
    final today = AppDateUtils.dateOnly(now);
    return DateTime(
      today.year,
      today.month,
      today.day - (editableDayCount - 1),
    );
  }

  static bool canEdit(DateTime date, {required DateTime now}) {
    final normalizedDate = AppDateUtils.dateOnly(date);
    final today = AppDateUtils.dateOnly(now);
    final earliestDate = earliestEditableDate(today);

    return !normalizedDate.isBefore(earliestDate) &&
        !normalizedDate.isAfter(today);
  }

  static void requireEditable(DateTime date, {required DateTime now}) {
    if (canEdit(date, now: now)) {
      return;
    }

    throw ArgumentError.value(
      date,
      'date',
      'Tracker data can only be edited for today and the previous 6 days.',
    );
  }

  static List<DateTime> editableDates(DateTime now) {
    final today = AppDateUtils.dateOnly(now);
    return List<DateTime>.generate(
      editableDayCount,
      (index) => DateTime(today.year, today.month, today.day - index),
      growable: false,
    );
  }
}
