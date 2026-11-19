enum ReminderMode {
  fixedTime,
  beforePrayerStart,
  afterPrayerStart,
  beforePrayerEnd,
  beforeJamaah,
  afterJamaah,
}

/// The offset slider's upper end: up to four hours before Fajr (Tahajjud,
/// Suhur), an hour elsewhere, and never below the saved [offset].
int reminderOffsetSliderMax(
  ReminderMode mode,
  String anchorPrayer,
  int offset,
) {
  final base = mode == ReminderMode.beforePrayerStart && anchorPrayer == 'fajr'
      ? 240
      : 60;
  return offset > base ? (offset + 4) ~/ 5 * 5 : base;
}
