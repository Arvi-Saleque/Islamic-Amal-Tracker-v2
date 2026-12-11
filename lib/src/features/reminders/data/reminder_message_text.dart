import 'dart:ui' show Locale;

import 'package:timezone/timezone.dart' as tz;

import '../../../core/database/app_database.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../../prayer/data/prayer_time_anchor.dart';
import '../../prayer/data/prayer_time_models.dart';
import '../../prayer/data/prayer_time_zone.dart';
import '../../prayer/domain/prayer_gender.dart';
import '../../tracker/presentation/daily_amal/utils/daily_amal_l10n_helper.dart';
import '../../tracker/presentation/dhikr/utils/dhikr_l10n_helper.dart';
import '../../tracker/presentation/reading/utils/reading_l10n_helper.dart';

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
    _countdownPrayerByTitleKey[reminderTitleKeyOf(rule)];

/// The eight core reminders by id, for a row that lost its `titleKey`
/// (2.3.7 customer: the Maghrib full screen said "Maghrib Prayer" in a
/// Bangla app and had no countdown). Startup repair puts the key back, but
/// reminders rebuilt before that (after a sync pull) used the bare row.
const Map<String, String> _coreTitleKeyById = {
  'core_prayer_fajr': 'core_reminder_fajr',
  'core_prayer_dhuhr': 'core_reminder_dhuhr',
  'core_prayer_asr': 'core_reminder_asr',
  'core_prayer_maghrib': 'core_reminder_maghrib',
  'core_prayer_isha': 'core_reminder_isha',
  'core_azkar_morning': 'core_reminder_morning_azkar',
  'core_azkar_evening': 'core_reminder_evening_azkar',
  'core_night_amal': 'core_reminder_night_amal',
};

/// The eight core reminders by what they remind of. A core row pulled from
/// the account on a new phone keeps the server's id (not `core_prayer_*`),
/// so the id map above misses it (2.3.9 customer: the Dhuhr jamaat full
/// screen said "Dhuhr Prayer" in a Bangla app, with no countdown).
const Map<String, String> _coreTitleKeyByTarget = {
  'prayer:fajr': 'core_reminder_fajr',
  'prayer:dhuhr': 'core_reminder_dhuhr',
  'prayer:asr': 'core_reminder_asr',
  'prayer:maghrib': 'core_reminder_maghrib',
  'prayer:isha': 'core_reminder_isha',
  'custom:morning_azkar': 'core_reminder_morning_azkar',
  'custom:evening_azkar': 'core_reminder_evening_azkar',
  'custom:night_amal': 'core_reminder_night_amal',
};

/// [rule]'s title key, or a core reminder's own key when the row has none.
String? reminderTitleKeyOf(ReminderRule rule) {
  final key = rule.titleKey;
  if (key != null && key.isNotEmpty) return key;
  if (!rule.isCore) return null;
  return _coreTitleKeyById[rule.id] ??
      _coreTitleKeyByTarget['${rule.targetType}:${rule.targetId}'];
}

/// Title keys of the app's own reminders (core and presets).
const List<String> _reminderTitleKeys = [
  'core_reminder_fajr',
  'core_reminder_dhuhr',
  'core_reminder_asr',
  'core_reminder_maghrib',
  'core_reminder_isha',
  'core_reminder_morning_azkar',
  'core_reminder_evening_azkar',
  'core_reminder_night_amal',
  'tahajjudWakeupPreset',
  'suhurReminderPreset',
  'surahKahfFridayPreset',
  'jumuahPrepPreset',
  'sleepReminderFajrPreset',
  'streakProtectionPreset',
  'presetSurahYasin',
  'presetSurahWaqiah',
  'presetReadSurahMulk',
];

/// The text of an app reminder's [key] in [l10n], or `null` for another key.
String? reminderTitleForKey(AppLocalizations l10n, String key) {
  return switch (key) {
    'core_reminder_fajr' || 'corePrayerFajr' => l10n.core_reminder_fajr,
    'core_reminder_dhuhr' || 'corePrayerDhuhr' => l10n.core_reminder_dhuhr,
    'core_reminder_asr' || 'corePrayerAsr' => l10n.core_reminder_asr,
    'core_reminder_maghrib' ||
    'corePrayerMaghrib' => l10n.core_reminder_maghrib,
    'core_reminder_isha' || 'corePrayerIsha' => l10n.core_reminder_isha,
    'core_reminder_morning_azkar' ||
    'coreAzkarMorning' => l10n.core_reminder_morning_azkar,
    'core_reminder_evening_azkar' ||
    'coreAzkarEvening' => l10n.core_reminder_evening_azkar,
    'core_reminder_night_amal' ||
    'coreNightAmal' => l10n.core_reminder_night_amal,
    'tahajjudWakeupPreset' => l10n.tahajjudWakeupPreset,
    'suhurReminderPreset' => l10n.suhurReminderPreset,
    'surahKahfFridayPreset' => l10n.surahKahfFridayPreset,
    'jumuahPrepPreset' => l10n.jumuahPrepPreset,
    'sleepReminderFajrPreset' => l10n.sleepReminderFajrPreset,
    'streakProtectionPreset' => l10n.streakProtectionPreset,
    'presetSurahYasin' => l10n.presetSurahYasin,
    'presetSurahWaqiah' => l10n.presetSurahWaqiah,
    'presetReadSurahMulk' => l10n.presetReadSurahMulk,
    _ => null,
  };
}

Map<String, String>? _reminderKeyByTitleCache;

/// The app reminder key whose English or Bangla text is [title] (a row
/// that lost its key keeps the text it was made with; the old seed's
/// English titles too), or `null`.
String? reminderTitleKeyForText(String title) {
  final cache = _reminderKeyByTitleCache ??= () {
    final map = <String, String>{
      'evening dhikr': 'core_reminder_evening_azkar',
      'night amal tracker': 'core_reminder_night_amal',
    };
    for (final code in const ['en', 'bn']) {
      final l10n = lookupAppLocalizations(Locale(code));
      for (final key in _reminderTitleKeys) {
        final text = reminderTitleForKey(l10n, key);
        if (text != null) map[text.trim().toLowerCase()] = key;
      }
    }
    return map;
  }();
  return cache[title.trim().toLowerCase()];
}

/// The title to show for a reminder in the app's language: the text of its
/// key, else of the app reminder or amal/dhikr/reading preset its stored
/// title names (in either language), else the stored title, which the user
/// typed (2.3.9 customer: "mixed Bangla and English in many places").
String reminderTitleText(
  AppLocalizations l10n,
  String? titleKey,
  String storedTitle,
) {
  final key = (titleKey != null && titleKey.isNotEmpty)
      ? titleKey
      : reminderTitleKeyForText(storedTitle);
  if (key != null) {
    final text = reminderTitleForKey(l10n, key);
    if (text != null) return text;
  }
  for (final localize in <String Function(AppLocalizations, String)>[
    DailyAmalL10nHelper.localizeItemTitleWithL10n,
    DhikrL10nHelper.localizeItemTitleWithL10n,
    ReadingL10nHelper.localizeItemTitleWithL10n,
  ]) {
    final text = localize(l10n, storedTitle);
    if (text != storedTitle) return text;
  }
  if (storedTitle.trim().toLowerCase() == 'daily reflection') {
    return l10n.muhasabahDailyReflectionTab;
  }
  return storedTitle;
}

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

const _corePrayerTitleKeys = {
  'core_reminder_fajr',
  'corePrayerFajr',
  'core_reminder_dhuhr',
  'corePrayerDhuhr',
  'core_reminder_asr',
  'corePrayerAsr',
  'core_reminder_maghrib',
  'corePrayerMaghrib',
  'core_reminder_isha',
  'corePrayerIsha',
};

/// Whether a core reminder is Friday's Jumu'ah: the Dhuhr one, ringing on a
/// Friday, for a brother (or, not answered, with the Jumu'ah switch on;
/// [jumuahActiveFor]). The owner, 2026-12-11: on that day a brother's
/// reminder says Jumu'ah, never Dhuhr.
bool isJumuahCoreReminder(
  String? titleKey, {
  DateTime? notifyAt,
  PrayerGender? gender,
  bool jumuahSwitch = false,
}) {
  final isDhuhr =
      titleKey == 'core_reminder_dhuhr' || titleKey == 'corePrayerDhuhr';
  if (!isDhuhr || notifyAt == null) return false;
  return isJumuahOn(
    notifyAt.toLocal(),
    jumuahActive: jumuahActiveFor(gender, trackingSetting: jumuahSwitch),
  );
}

/// Title of a core reminder when it differs from its stored one: "জুমুআর
/// নামাজ" for [isJumuahCoreReminder]; otherwise null.
String? coreReminderTitle(
  AppLocalizations l10n,
  String? titleKey, {
  DateTime? notifyAt,
  PrayerGender? gender,
  bool jumuahSwitch = false,
}) {
  if (isJumuahCoreReminder(
    titleKey,
    notifyAt: notifyAt,
    gender: gender,
    jumuahSwitch: jumuahSwitch,
  )) {
    return l10n.coreReminderJumuahTitle;
  }
  return null;
}

/// Body of a core reminder. Prayer reminders get the time left until
/// [windowEnd] when it is known and still ahead of [notifyAt]; otherwise the
/// same text without it.
///
/// By [gender] (reminder plan, 2026-11-18): a woman's say "pray at awal",
/// a man's "with the jamaat in the mosque", and a man's Dhuhr on a Friday
/// is about Jumu'ah. Not answered: the texts per prayer, as before.
String? coreReminderBody(
  AppLocalizations l10n,
  String? titleKey, {
  DateTime? notifyAt,
  DateTime? windowEnd,
  PrayerGender? gender,
  bool jumuahSwitch = false,
}) {
  if (isJumuahCoreReminder(
    titleKey,
    notifyAt: notifyAt,
    gender: gender,
    jumuahSwitch: jumuahSwitch,
  )) {
    return l10n.coreReminderJumuahBody;
  }
  String? remaining;
  if (notifyAt != null && windowEnd != null && windowEnd.isAfter(notifyAt)) {
    remaining = formatReminderRemaining(l10n, windowEnd.difference(notifyAt));
  }
  if (gender != null && _corePrayerTitleKeys.contains(titleKey)) {
    if (gender == PrayerGender.female) {
      return remaining == null
          ? l10n.coreReminderAwalBodyPlain
          : l10n.coreReminderAwalBody(remaining);
    }
    return remaining == null
        ? l10n.coreReminderJamaatBodyPlain
        : l10n.coreReminderJamaatBody(remaining);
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

/// The dhikr text an alarm's dhikr mission shows. Older alarms saved the
/// English default "Subhanallah"; it is shown in the app's language.
String missionDhikrDisplayText(AppLocalizations l10n, String? text) {
  final value = text?.trim() ?? '';
  if (value.isEmpty || value == 'Subhanallah') {
    return l10n.reminderMissionDhikrDefault;
  }
  return value;
}
