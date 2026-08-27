import 'package:drift/drift.dart';

/// Stores a calendar day independently from the device timezone.
///
/// Calendar days are domain values, not instants. Persisting local midnight as
/// a unix timestamp makes the same row decode to a different day after a
/// timezone change. This converter keeps the Dart API as [DateTime] while the
/// SQLite representation is the canonical `yyyy-MM-dd` text form.
final class CalendarDayConverter extends TypeConverter<DateTime, String> {
  const CalendarDayConverter();

  @override
  DateTime fromSql(String fromDb) {
    final match = _canonicalPattern.firstMatch(fromDb.trim());
    if (match == null) {
      throw FormatException('Invalid calendar day: $fromDb');
    }

    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final value = DateTime(year, month, day);

    if (value.year != year || value.month != month || value.day != day) {
      throw FormatException('Invalid calendar day: $fromDb');
    }

    return value;
  }

  @override
  String toSql(DateTime value) {
    final year = value.year.toString().padLeft(4, '0');
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  static final RegExp _canonicalPattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');
}

/// Converter-aware query helpers for calendar-day columns.
///
/// Drift exposes converter-backed columns as their SQL type (String) inside
/// query expressions. Equality can use Drift's built-in equalsValue, while
/// ordered comparisons need the Dart [DateTime] value converted explicitly.
/// Canonical yyyy-MM-dd text is lexicographically ordered by calendar day.
extension CalendarDayColumnComparisons
    on GeneratedColumnWithTypeConverter<DateTime, String> {
  Expression<bool> isCalendarDayValue(DateTime value) => equalsValue(value);

  Expression<bool> isNotCalendarDayValue(DateTime value) =>
      equalsValue(value).not();

  Expression<bool> isBiggerOrEqualCalendarDayValue(DateTime value) =>
      isBiggerOrEqualValue(converter.toSql(value)!);

  Expression<bool> isBiggerThanCalendarDayValue(DateTime value) =>
      isBiggerThanValue(converter.toSql(value)!);

  Expression<bool> isSmallerOrEqualCalendarDayValue(DateTime value) =>
      isSmallerOrEqualValue(converter.toSql(value)!);

  Expression<bool> isSmallerThanCalendarDayValue(DateTime value) =>
      isSmallerThanValue(converter.toSql(value)!);

  Expression<bool> isBetweenCalendarDayValues(
    DateTime lower,
    DateTime upper, {
    bool not = false,
  }) => isBetweenValues(
    converter.toSql(lower)!,
    converter.toSql(upper)!,
    not: not,
  );
}
