class AppDateUtils {
  const AppDateUtils._();

  static DateTime dateOnly(DateTime value) {
    return DateTime(value.year, value.month, value.day);
  }

  /// Moves by calendar dates while preserving the wall-clock components.
  ///
  /// `DateTime.add(Duration(days: 1))` adds an elapsed 24 hours, which can
  /// change the local hour or repeat a date when daylight-saving time changes.
  static DateTime addCalendarDays(DateTime value, int days) {
    if (value.isUtc) {
      return DateTime.utc(
        value.year,
        value.month,
        value.day + days,
        value.hour,
        value.minute,
        value.second,
        value.millisecond,
        value.microsecond,
      );
    }
    return DateTime(
      value.year,
      value.month,
      value.day + days,
      value.hour,
      value.minute,
      value.second,
      value.millisecond,
      value.microsecond,
    );
  }

  static bool isSameDate(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  static DateTime shiftMonth(DateTime date, int direction) {
    final targetMonth = DateTime(date.year, date.month + direction);
    final lastDay = DateTime(targetMonth.year, targetMonth.month + 1, 0).day;
    return DateTime(
      targetMonth.year,
      targetMonth.month,
      date.day.clamp(1, lastDay).toInt(),
    );
  }

  static List<(int, int)> consecutiveCalendarMonths(
    DateTime baseDate,
    int count,
  ) {
    if (count <= 0) return const [];

    return List.generate(count, (index) {
      final month = DateTime(baseDate.year, baseDate.month + index, 1);

      return (month.year, month.month);
    });
  }
}
