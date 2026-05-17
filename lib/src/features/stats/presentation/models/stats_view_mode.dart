part of '../stats_screen.dart';

enum StatsViewMode {
  today,
  week,
  month,
  calendar;

  String label(AppLocalizations l10n) {
    return switch (this) {
      StatsViewMode.today => l10n.statsModeToday,
      StatsViewMode.week => l10n.statsModeWeek,
      StatsViewMode.month => l10n.statsModeMonth,
      StatsViewMode.calendar => l10n.statsModeCalendar,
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
