import '../../../core/database/database_enums.dart';
import '../../../core/localization/generated/app_localizations.dart';

class ReminderPreset {
  final String id;
  final String titleKey;
  final String subtitleKey;
  final String defaultNoteKey;
  final String categoryName;
  final String iconKey;
  final String colorToken;
  final ReminderScheduleType scheduleType;
  final int? defaultHour;
  final int? defaultMinute;
  final String? prayerAnchor;
  final int? offsetMinutes;
  final List<int>? weekdays;

  const ReminderPreset({
    required this.id,
    required this.titleKey,
    required this.subtitleKey,
    required this.defaultNoteKey,
    required this.categoryName,
    required this.iconKey,
    required this.colorToken,
    required this.scheduleType,
    this.defaultHour,
    this.defaultMinute,
    this.prayerAnchor,
    this.offsetMinutes,
    this.weekdays,
  });
}

/// Minutes before Fajr the Tahajjud preset rings: a usual night's last third.
const tahajjudReminderMinutesBeforeFajr = 220;

const List<ReminderPreset> reminderPresets = [
  ReminderPreset(
    id: 'tahajjud_wakeup',
    titleKey: 'tahajjudWakeupPreset',
    subtitleKey: 'tahajjudWakeupPresetSubtitle',
    defaultNoteKey: 'tahajjudWakeupPresetNote',
    categoryName: 'Worship',
    iconKey: 'mosque_rounded',
    colorToken: 'prayer',
    scheduleType: ReminderScheduleType.beforePrayer,
    prayerAnchor: 'fajr',
    // The night's last third, as the routine's Tahajjud block reminder rings
    // (PrayerMinutes.fallback.nightLastThirdBeforeFajr): a reminder can't
    // follow the third day by day.
    offsetMinutes: tahajjudReminderMinutesBeforeFajr,
  ),
  ReminderPreset(
    id: 'suhur_reminder',
    titleKey: 'suhurReminderPreset',
    subtitleKey: 'suhurReminderPresetSubtitle',
    defaultNoteKey: 'suhurReminderPresetNote',
    categoryName: 'Worship',
    iconKey: 'restaurant_rounded',
    colorToken: 'prayer',
    scheduleType: ReminderScheduleType.beforePrayer,
    prayerAnchor: 'fajr',
    offsetMinutes: 60,
  ),
  ReminderPreset(
    id: 'surah_kahf_friday',
    titleKey: 'surahKahfFridayPreset',
    subtitleKey: 'surahKahfFridayPresetSubtitle',
    defaultNoteKey: 'surahKahfFridayPresetNote',
    categoryName: 'Worship',
    iconKey: 'menu_book_rounded',
    colorToken: 'reading',
    scheduleType: ReminderScheduleType.fixedTime,
    defaultHour: 7,
    defaultMinute: 30,
    weekdays: [5], // Friday
  ),
  ReminderPreset(
    id: 'jumuah_prep_preset',
    titleKey: 'jumuahPrepPreset',
    subtitleKey: 'jumuahPrepPresetSubtitle',
    defaultNoteKey: 'jumuahPrepPresetNote',
    categoryName: 'Worship',
    iconKey: 'mosque_rounded',
    colorToken: 'prayer',
    scheduleType: ReminderScheduleType.fixedTime,
    defaultHour: 11,
    defaultMinute: 30,
    weekdays: [5], // Friday
  ),
  ReminderPreset(
    id: 'sleep_reminder_fajr',
    titleKey: 'sleepReminderFajrPreset',
    subtitleKey: 'sleepReminderFajrPresetSubtitle',
    defaultNoteKey: 'sleepReminderFajrPresetNote',
    categoryName: 'Personal',
    iconKey: 'nights_stay_rounded',
    colorToken: 'settings',
    scheduleType: ReminderScheduleType.fixedTime,
    // 9:30 pm: not in the same minute as the core "before sleep" (10 pm).
    defaultHour: 21,
    defaultMinute: 30,
  ),
  ReminderPreset(
    id: 'streak_protection',
    titleKey: 'streakProtectionPreset',
    subtitleKey: 'streakProtectionPresetSubtitle',
    defaultNoteKey: 'streakProtectionPresetNote',
    categoryName: 'Personal',
    iconKey: 'volunteer_activism_rounded',
    colorToken: 'amal',
    scheduleType: ReminderScheduleType.fixedTime,
    defaultHour: 21,
    defaultMinute: 30,
  ),
];

String resolvePresetTitle(AppLocalizations l10n, String key) {
  switch (key) {
    case 'tahajjudWakeupPreset':
      return l10n.tahajjudWakeupPreset;
    case 'suhurReminderPreset':
      return l10n.suhurReminderPreset;
    case 'surahKahfFridayPreset':
      return l10n.surahKahfFridayPreset;
    case 'jumuahPrepPreset':
      return l10n.jumuahPrepPreset;
    case 'sleepReminderFajrPreset':
      return l10n.sleepReminderFajrPreset;
    case 'streakProtectionPreset':
      return l10n.streakProtectionPreset;
    default:
      return key;
  }
}

String resolvePresetSubtitle(AppLocalizations l10n, String key) {
  switch (key) {
    case 'tahajjudWakeupPresetSubtitle':
      return l10n.tahajjudWakeupPresetSubtitle;
    case 'suhurReminderPresetSubtitle':
      return l10n.suhurReminderPresetSubtitle;
    case 'surahKahfFridayPresetSubtitle':
      return l10n.surahKahfFridayPresetSubtitle;
    case 'jumuahPrepPresetSubtitle':
      return l10n.jumuahPrepPresetSubtitle;
    case 'sleepReminderFajrPresetSubtitle':
      return l10n.sleepReminderFajrPresetSubtitle;
    case 'streakProtectionPresetSubtitle':
      return l10n.streakProtectionPresetSubtitle;
    default:
      return key;
  }
}

String resolvePresetNote(AppLocalizations l10n, String key) {
  switch (key) {
    case 'tahajjudWakeupPresetNote':
      return l10n.tahajjudWakeupPresetNote;
    case 'suhurReminderPresetNote':
      return l10n.suhurReminderPresetNote;
    case 'surahKahfFridayPresetNote':
      return l10n.surahKahfFridayPresetNote;
    case 'jumuahPrepPresetNote':
      return l10n.jumuahPrepPresetNote;
    case 'sleepReminderFajrPresetNote':
      return l10n.sleepReminderFajrPresetNote;
    case 'streakProtectionPresetNote':
      return l10n.streakProtectionPresetNote;
    default:
      return key;
  }
}
