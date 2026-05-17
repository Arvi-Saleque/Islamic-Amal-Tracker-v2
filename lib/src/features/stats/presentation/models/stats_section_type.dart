part of '../stats_screen.dart';

enum StatsSectionType {
  prayer,
  dailyAmal,
  dhikr,
  reading,
  reflection,
  kaza;

  String get label {
    return switch (this) {
      StatsSectionType.prayer => 'Prayer',
      StatsSectionType.dailyAmal => 'Daily Amal',
      StatsSectionType.dhikr => 'Dhikr',
      StatsSectionType.reading => 'Reading',
      StatsSectionType.reflection => 'Reflection',
      StatsSectionType.kaza => 'Kaza',
    };
  }

  IconData get icon {
    return switch (this) {
      StatsSectionType.prayer => Icons.mosque_outlined,
      StatsSectionType.dailyAmal => Icons.checklist_outlined,
      StatsSectionType.dhikr => Icons.repeat_outlined,
      StatsSectionType.reading => Icons.auto_stories_outlined,
      StatsSectionType.reflection => Icons.shield_outlined,
      StatsSectionType.kaza => Icons.history_rounded,
    };
  }

  Color accent(AppThemeTokens tokens) {
    return switch (this) {
      StatsSectionType.prayer => tokens.prayerAccent,
      StatsSectionType.dailyAmal => tokens.amalAccent,
      StatsSectionType.dhikr => tokens.dhikrAccent,
      StatsSectionType.reading => tokens.readingAccent,
      StatsSectionType.reflection => tokens.reflectionAccent,
      StatsSectionType.kaza => tokens.warningColor,
    };
  }
}
