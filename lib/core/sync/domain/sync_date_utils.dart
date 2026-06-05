/// Utility to format dates strictly as YYYY-MM-DD for Supabase 'date' type columns.
/// Ensures the local calendar date is used, preventing UTC offset shifts.
String syncDateOnly(DateTime value) {
  final local = value.toLocal();
  final year = local.year.toString().padLeft(4, '0');
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

/// Utility to parse a YYYY-MM-DD string exactly as a local midnight DateTime.
/// Prevents accidental UTC conversion if a timestamp string is ever passed.
DateTime parseLocalDateOnly(String yyyyMmDd) {
  final trimmed = yyyyMmDd.trim().split('T').first;
  final parts = trimmed.split('-');
  if (parts.length >= 3) {
    final year = int.tryParse(parts[0]) ?? 1970;
    final month = int.tryParse(parts[1]) ?? 1;
    final day = int.tryParse(parts[2]) ?? 1;
    return DateTime(year, month, day);
  }
  final parsed = DateTime.parse(trimmed);
  return DateTime(parsed.year, parsed.month, parsed.day);
}
