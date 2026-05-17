part of 'prayer_notification_scheduler.dart';

/// Human-readable label for a prayer name key (e.g. 'fajr' → 'Fajr').
String prayerLabel(String name) {
  return switch (name) {
    'fajr' => 'Fajr',
    'dhuhr' => 'Dhuhr',
    'asr' => 'Asr',
    'maghrib' => 'Maghrib',
    'isha' => 'Isha',
    _ => name,
  };
}

/// ISO date string used as part of notification IDs (e.g. '2025-05-20').
String prayerNotifDateStr(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Deterministic notification ID for a user prayer-relative rule on a given date.
int prayerRelativeRuleNotificationId(String ruleId, String dateStr) =>
    _hashNotifId('prel:$ruleId:$dateStr');

int _hashNotifId(String key) {
  final hash = key.codeUnits.fold<int>(0, (v, c) => (v * 31 + c) & 0x7fffffff);
  return hash == 0 ? 999 : hash;
}

int _defaultPrayerNotificationId(String prayer, String dateStr) =>
    _hashNotifId('def_prayer:$prayer:$dateStr');

int _dhikrNotificationId(String type, String dateStr) =>
    _hashNotifId('def_dhikr:$type:$dateStr');
