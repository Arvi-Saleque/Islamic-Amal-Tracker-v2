class AppDateUtils {
  const AppDateUtils._();

  static DateTime dateOnly(DateTime value) {
    return DateTime(value.year, value.month, value.day);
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
