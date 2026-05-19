import '../../../../core/database/database_enums.dart';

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

const List<ReminderPreset> reminderPresets = [
  ReminderPreset(
    id: 'tahajjud',
    titleKey: 'tahajjudReminder',
    subtitleKey: 'tahajjudReminderSubtitle',
    defaultNoteKey: 'tahajjudReminderNote',
    categoryName: 'Worship',
    iconKey: 'mosque_rounded',
    colorToken: 'prayer',
    scheduleType: ReminderScheduleType.beforePrayer,
    prayerAnchor: 'fajr',
    offsetMinutes: 60,
  ),
  ReminderPreset(
    id: 'suhur',
    titleKey: 'suhurReminder',
    subtitleKey: 'suhurReminderSubtitle',
    defaultNoteKey: 'suhurReminderNote',
    categoryName: 'Worship',
    iconKey: 'restaurant_rounded',
    colorToken: 'prayer',
    scheduleType: ReminderScheduleType.beforePrayer,
    prayerAnchor: 'fajr',
    offsetMinutes: 45,
  ),
  ReminderPreset(
    id: 'chasht_duha',
    titleKey: 'chashtDuhaReminder',
    subtitleKey: 'chashtDuhaReminderSubtitle',
    defaultNoteKey: 'chashtDuhaReminderNote',
    categoryName: 'Worship',
    iconKey: 'wb_sunny_rounded',
    colorToken: 'amal',
    scheduleType: ReminderScheduleType.fixedTime,
    defaultHour: 8,
    defaultMinute: 30,
  ),
  ReminderPreset(
    id: 'morning_azkar',
    titleKey: 'morningAzkarReminder',
    subtitleKey: 'morningAzkarReminderSubtitle',
    defaultNoteKey: 'morningAzkarReminderNote',
    categoryName: 'Worship',
    iconKey: 'brightness_5_rounded',
    colorToken: 'amal',
    scheduleType: ReminderScheduleType.afterPrayer,
    prayerAnchor: 'fajr',
    offsetMinutes: 15,
  ),
  ReminderPreset(
    id: 'evening_azkar',
    titleKey: 'eveningAzkarReminder',
    subtitleKey: 'eveningAzkarReminderSubtitle',
    defaultNoteKey: 'eveningAzkarReminderNote',
    categoryName: 'Worship',
    iconKey: 'nights_stay_rounded',
    colorToken: 'amal',
    scheduleType: ReminderScheduleType.afterPrayer,
    prayerAnchor: 'asr',
    offsetMinutes: 15,
  ),
  ReminderPreset(
    id: 'friday_surah_kahf',
    titleKey: 'fridaySurahKahfReminder',
    subtitleKey: 'fridaySurahKahfReminderSubtitle',
    defaultNoteKey: 'fridaySurahKahfReminderNote',
    categoryName: 'Worship',
    iconKey: 'menu_book_rounded',
    colorToken: 'reading',
    scheduleType: ReminderScheduleType.fixedTime,
    defaultHour: 9,
    defaultMinute: 0,
    weekdays: [5], // Friday
  ),
  ReminderPreset(
    id: 'daily_quran',
    titleKey: 'dailyQuranReminder',
    subtitleKey: 'dailyQuranReminderSubtitle',
    defaultNoteKey: 'dailyQuranReminderNote',
    categoryName: 'Worship',
    iconKey: 'auto_stories_rounded',
    colorToken: 'reading',
    scheduleType: ReminderScheduleType.fixedTime,
    defaultHour: 21,
    defaultMinute: 0,
  ),
  ReminderPreset(
    id: 'istighfar',
    titleKey: 'istighfarReminder',
    subtitleKey: 'istighfarReminderSubtitle',
    defaultNoteKey: 'istighfarReminderNote',
    categoryName: 'Worship',
    iconKey: 'favorite_rounded',
    colorToken: 'dua',
    scheduleType: ReminderScheduleType.fixedTime,
    defaultHour: 22,
    defaultMinute: 0,
  ),
  ReminderPreset(
    id: 'salawat',
    titleKey: 'salawatReminder',
    subtitleKey: 'salawatReminderSubtitle',
    defaultNoteKey: 'salawatReminderNote',
    categoryName: 'Worship',
    iconKey: 'volunteer_activism_rounded',
    colorToken: 'dua',
    scheduleType: ReminderScheduleType.fixedTime,
    defaultHour: 18,
    defaultMinute: 0,
  ),
  ReminderPreset(
    id: 'sadaqah',
    titleKey: 'sadaqahReminder',
    subtitleKey: 'sadaqahReminderSubtitle',
    defaultNoteKey: 'sadaqahReminderNote',
    categoryName: 'Worship',
    iconKey: 'volunteer_activism_rounded',
    colorToken: 'settings',
    scheduleType: ReminderScheduleType.fixedTime,
    defaultHour: 10,
    defaultMinute: 0,
    weekdays: [5], // Friday
  ),
];
