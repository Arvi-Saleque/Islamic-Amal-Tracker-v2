import 'package:timezone/timezone.dart' as tz;

import '../../../core/database/app_database.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../../prayer/data/prayer_time_anchor.dart';
import '../../prayer/data/prayer_time_models.dart';
import '../../prayer/data/prayer_time_zone.dart';

/// Core prayer reminders whose text shows how long the prayer window has
/// left (user's choice: not Isha).
const Map<String, String> _countdownPrayerByTitleKey = {
  'core_reminder_fajr': 'fajr',
  'core_reminder_dhuhr': 'dhuhr',
  'core_reminder_asr': 'asr',
  'core_reminder_maghrib': 'maghrib',
};

/// The prayer whose window [rule] counts down to, or `null`.
String? countdownPrayerFor(ReminderRule rule) =>
    _countdownPrayerByTitleKey[rule.titleKey];

/// End of [prayerName]'s window on [date]: Fajr -> sunrise, Dhuhr -> Asr,
/// Asr -> Maghrib, Maghrib -> Isha.
tz.TZDateTime? prayerWindowEndAt({
  required String prayerName,
  required DateTime date,
  required DailyPrayerTimes times,
}) {
  final end = resolvePrayerEndAnchor(
    prayerName: prayerName,
    prayerDate: date,
    prayerTimes: times,
    nextDayPrayerTimes: null,
  );
  if (end == null) return null;
  return prayerWallClockDateTime(
    date: end.date,
    time: end.time,
    timezone: times.timezone,
    fallback: tz.local,
  );
}

/// "১ ঘণ্টা ১৫ মিনিট" / "৪৫ মিনিট" / "২ ঘণ্টা", digits in the app language.
String formatReminderRemaining(AppLocalizations l10n, Duration remaining) {
  final totalMinutes = remaining.inMinutes < 0 ? 0 : remaining.inMinutes;
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  String digits(int value) =>
      AppTimeFormatter.localizeDigits('$value', l10n.localeName);
  if (hours == 0) return l10n.reminderRemainingMinutes(digits(minutes));
  if (minutes == 0) return l10n.reminderRemainingHours(digits(hours));
  return l10n.reminderRemainingHoursMinutes(digits(hours), digits(minutes));
}

/// Body of a core reminder. Prayer reminders get the time left until
/// [windowEnd] when it is known and still ahead of [notifyAt]; otherwise the
/// same text without it.
String? coreReminderBody(
  AppLocalizations l10n,
  String? titleKey, {
  DateTime? notifyAt,
  DateTime? windowEnd,
}) {
  String? remaining;
  if (notifyAt != null && windowEnd != null && windowEnd.isAfter(notifyAt)) {
    remaining = formatReminderRemaining(l10n, windowEnd.difference(notifyAt));
  }
  return switch (titleKey) {
    'core_reminder_fajr' || 'corePrayerFajr' =>
      remaining == null
          ? l10n.core_reminder_fajr_body_plain
          : l10n.core_reminder_fajr_body(remaining),
    'core_reminder_dhuhr' || 'corePrayerDhuhr' =>
      remaining == null
          ? l10n.core_reminder_dhuhr_body_plain
          : l10n.core_reminder_dhuhr_body(remaining),
    'core_reminder_asr' || 'corePrayerAsr' =>
      remaining == null
          ? l10n.core_reminder_asr_body_plain
          : l10n.core_reminder_asr_body(remaining),
    'core_reminder_maghrib' || 'corePrayerMaghrib' =>
      remaining == null
          ? l10n.core_reminder_maghrib_body_plain
          : l10n.core_reminder_maghrib_body(remaining),
    'core_reminder_isha' || 'corePrayerIsha' => l10n.core_reminder_isha_body,
    'core_reminder_morning_azkar' ||
    'coreAzkarMorning' => l10n.core_reminder_morning_azkar_body,
    'core_reminder_evening_azkar' ||
    'coreAzkarEvening' => l10n.core_reminder_evening_azkar_body,
    'core_reminder_night_amal' ||
    'coreNightAmal' => l10n.core_reminder_night_amal_body,
    _ => null,
  };
}

/// Jamaah reminders: "জামাত {time}-এ, প্রস্তুতি নিন।"
/// The time is written as h:mm (12-hour) with digits in the app language;
/// no DateFormat, so it also works where locale data is not loaded.
String jamaahReminderBodyText(AppLocalizations l10n, DateTime jamaahAt) {
  final hour = jamaahAt.hour % 12 == 0 ? 12 : jamaahAt.hour % 12;
  final minute = jamaahAt.minute.toString().padLeft(2, '0');
  return l10n.jamaahReminderBody(
    AppTimeFormatter.localizeDigits('$hour:$minute', l10n.localeName),
  );
}
