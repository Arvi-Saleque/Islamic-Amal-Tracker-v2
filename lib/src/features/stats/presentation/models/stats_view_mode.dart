part of '../stats_screen.dart';

enum StatsViewMode {
  today,
  week,
  month,
  calendar;

  String get label {
    return switch (this) {
      StatsViewMode.today => 'Today',
      StatsViewMode.week => 'Week',
      StatsViewMode.month => 'Month',
      StatsViewMode.calendar => 'Calendar',
    };
  }

  IconData get icon {
    return switch (this) {
      StatsViewMode.today => Icons.today_outlined,
      StatsViewMode.week => Icons.view_week_outlined,
      StatsViewMode.month => Icons.calendar_view_month_outlined,
      StatsViewMode.calendar => Icons.event_note_outlined,
    };
  }
}
