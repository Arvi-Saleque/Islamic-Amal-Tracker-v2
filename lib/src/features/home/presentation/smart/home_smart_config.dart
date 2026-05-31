class HomeSmartConfig {
  const HomeSmartConfig._();

  /// Threshold in minutes for triggering the prayer ending urgency rule.
  static const int prayerEndingUrgencyMinutes = 20;

  /// Threshold in minutes for triggering the post-prayer follow-up rule.
  static const int postPrayerFollowUpMinutes = 30;

  /// Hour of the day when the day-ending completion rule becomes active (e.g., 21 for 9 PM).
  static const int dayEndingWindowStartHour = 21;
}
