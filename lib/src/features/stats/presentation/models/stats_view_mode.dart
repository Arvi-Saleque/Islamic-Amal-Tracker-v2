part of '../stats_screen.dart';

enum StatsViewMode {
  daily,
  weekly,
  monthly,
  calendar;

  String get label {
    return switch (this) {
      StatsViewMode.daily => 'Daily',
      StatsViewMode.weekly => 'Weekly',
      StatsViewMode.monthly => 'Monthly',
      StatsViewMode.calendar => 'Calendar',
    };
  }

  IconData get icon {
    return switch (this) {
      StatsViewMode.daily => Icons.today_outlined,
      StatsViewMode.weekly => Icons.view_week_outlined,
      StatsViewMode.monthly => Icons.calendar_view_month_outlined,
      StatsViewMode.calendar => Icons.event_note_outlined,
    };
  }
}
