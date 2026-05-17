import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../data/stats_models.dart';
import '../data/stats_repository_provider.dart';

part 'models/stats_section_type.dart';
part 'models/stats_view_mode.dart';
part 'providers/selected_stats_date_controller.dart';
part 'providers/selected_stats_mode_controller.dart';
part 'providers/stats_screen_providers.dart';
part 'widgets/calendar/stats_calendar_day_cell.dart';
part 'widgets/calendar/stats_calendar_grid.dart';
part 'widgets/calendar/stats_calendar_header.dart';
part 'widgets/calendar/stats_calendar_legend.dart';
part 'widgets/calendar/stats_calendar_view.dart';
part 'widgets/charts/monthly_activity_strip.dart';
part 'widgets/charts/section_progress_breakdown.dart';
part 'widgets/charts/weekly_progress_strip.dart';
part 'widgets/day_detail/day_amal_record_card.dart';
part 'widgets/day_detail/day_detail_header.dart';
part 'widgets/day_detail/day_detail_modal.dart';
part 'widgets/day_detail/day_detail_section.dart';
part 'widgets/day_detail/day_detail_sheet.dart';
part 'widgets/day_detail/day_detail_summary_card.dart';
part 'widgets/day_detail/day_dhikr_record_card.dart';
part 'widgets/day_detail/day_kaza_record_card.dart';
part 'widgets/day_detail/day_prayer_record_card.dart';
part 'widgets/day_detail/day_reading_record_card.dart';
part 'widgets/day_detail/day_record_progress_bar.dart';
part 'widgets/day_detail/day_record_status_badge.dart';
part 'widgets/day_detail/day_reflection_record_card.dart';
part 'widgets/stats_date_navigator.dart';
part 'widgets/stats_empty_state.dart';
part 'widgets/stats_hero_summary_card.dart';
part 'widgets/stats_insight_card.dart';
part 'widgets/stats_metric_strip.dart';
part 'widgets/stats_period_switcher.dart';
part 'widgets/stats_progress_ring.dart';
part 'widgets/stats_screen_header.dart';
part 'widgets/stats_section_card.dart';
part 'widgets/stats_section_grid.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final mode = ref.watch(selectedStatsModeProvider);
    final selectedDate = ref.watch(selectedStatsDateProvider);
    final normalizedDate = AppDateUtils.dateOnly(selectedDate);
    final visibleMonth = DateTime(normalizedDate.year, normalizedDate.month);
    final today = AppDateUtils.dateOnly(DateTime.now());
    final periodStats = ref.watch(
      statsPeriodProvider(
        StatsPeriodRequest(mode: mode, anchor: normalizedDate),
      ),
    );
    final dayDetail = ref.watch(statsDayDetailProvider(normalizedDate));

    void selectDate(DateTime date) {
      ref.read(selectedStatsDateProvider.notifier).select(date);
    }

    void shiftDate(int direction) {
      final shifted = switch (mode) {
        StatsViewMode.today => normalizedDate.add(Duration(days: direction)),
        StatsViewMode.week => normalizedDate.add(
          Duration(days: DateTime.daysPerWeek * direction),
        ),
        StatsViewMode.month => _shiftMonth(normalizedDate, direction),
        StatsViewMode.calendar => DateTime(
          normalizedDate.year,
          normalizedDate.month + direction,
        ),
      };
      selectDate(shifted);
    }

    return PremiumPageScaffold(
      header: StatsScreenHeader(
        dateLabel: _dateLabel(normalizedDate),
        onTodayPressed: () {
          ref
              .read(selectedStatsModeProvider.notifier)
              .select(StatsViewMode.today);
          selectDate(today);
        },
      ),
      children: [
        StatsPeriodSwitcher(
          value: mode,
          onChanged: (value) {
            ref.read(selectedStatsModeProvider.notifier).select(value);
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        periodStats.when(
          loading: () => PremiumLoadingCard(accentColor: tokens.reportsAccent),
          error: (error, _) => PremiumErrorCard(message: error.toString()),
          data: (report) {
            final sectionStats = statsSectionStats(context, report.days);
            return Column(
              children: [
                StatsDateNavigator(
                  report: report,
                  mode: mode,
                  onPrevious: () => shiftDate(-1),
                  onNext: () => shiftDate(1),
                ),
                const SizedBox(height: AppSpacing.lg),
                StatsHeroSummaryCard(report: report, mode: mode),
                const SizedBox(height: AppSpacing.lg),
                StatsQuickMetricStrip(stats: sectionStats),
                const SizedBox(height: AppSpacing.lg),
                StatsMainContent(
                  mode: mode,
                  report: report,
                  sectionStats: sectionStats,
                  visibleMonth: visibleMonth,
                  selectedDate: normalizedDate,
                  calendarDays: ref.watch(
                    statsCalendarMonthProvider(visibleMonth),
                  ),
                  dayDetail: dayDetail,
                  onSelectedDate: selectDate,
                ),
                const SizedBox(height: AppSpacing.lg),
                StatsInsightCard(
                  message: _simpleInsight(mode, report, sectionStats),
                  icon: Icons.lightbulb_outline_rounded,
                  accent: tokens.reportsAccent,
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class StatsMainContent extends StatelessWidget {
  const StatsMainContent({
    required this.mode,
    required this.report,
    required this.sectionStats,
    required this.visibleMonth,
    required this.selectedDate,
    required this.calendarDays,
    required this.dayDetail,
    required this.onSelectedDate,
    super.key,
  });

  final StatsViewMode mode;
  final PeriodStatsReport report;
  final List<StatsSectionStat> sectionStats;
  final DateTime visibleMonth;
  final DateTime selectedDate;
  final AsyncValue<List<CalendarDaySummary>> calendarDays;
  final AsyncValue<DayDetailReport> dayDetail;
  final ValueChanged<DateTime> onSelectedDate;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return switch (mode) {
      StatsViewMode.today => dayDetail.when(
        loading: () => PremiumLoadingCard(accentColor: tokens.reportsAccent),
        error: (error, _) => PremiumErrorCard(message: error.toString()),
        data: (report) => DayDetailContent(report: report),
      ),
      StatsViewMode.week => Column(
        children: [
          WeeklyProgressStrip(days: report.days),
          const SizedBox(height: AppSpacing.lg),
          SectionProgressBreakdown(stats: sectionStats),
        ],
      ),
      StatsViewMode.month => Column(
        children: [
          MonthlyActivityStrip(days: report.days),
          const SizedBox(height: AppSpacing.lg),
          SectionProgressBreakdown(stats: sectionStats),
        ],
      ),
      StatsViewMode.calendar => Column(
        children: [
          StatsCalendarView(
            visibleMonth: visibleMonth,
            selectedDate: selectedDate,
            days: calendarDays,
            onSelected: onSelectedDate,
          ),
          const SizedBox(height: AppSpacing.lg),
          dayDetail.when(
            loading: () =>
                PremiumLoadingCard(accentColor: tokens.reportsAccent),
            error: (error, _) => PremiumErrorCard(message: error.toString()),
            data: (report) => DayDetailContent(report: report),
          ),
        ],
      ),
    };
  }
}

String _heroTitle(StatsViewMode mode) {
  return switch (mode) {
    StatsViewMode.today => 'Your Amal Journey Today',
    StatsViewMode.week => "This Week's Consistency",
    StatsViewMode.month => 'Monthly Progress',
    StatsViewMode.calendar => 'Calendar Progress',
  };
}

String _heroSubtitle(StatsViewMode mode, PeriodStatsReport report) {
  return switch (mode) {
    StatsViewMode.today =>
      '${report.completedCount} of ${report.targetCount} targets completed',
    StatsViewMode.week =>
      '${report.activeDays} active days out of ${report.totalDays}',
    StatsViewMode.month => '${report.activeDays} active days',
    StatsViewMode.calendar => '${report.activeDays} active days this month',
  };
}

String _heroMessage(StatsViewMode mode, PeriodStatsReport report) {
  return switch (mode) {
    StatsViewMode.today =>
      '${report.progressPercent}% completed. ${_encouragementFor(report.overallProgress)}',
    StatsViewMode.week =>
      'Current streak: ${report.currentStreak} days. ${_encouragementFor(report.overallProgress)}',
    StatsViewMode.month =>
      'Best streak: ${report.bestStreak} days. ${_encouragementFor(report.overallProgress)}',
    StatsViewMode.calendar => _encouragementFor(report.overallProgress),
  };
}

String _simpleInsight(
  StatsViewMode mode,
  PeriodStatsReport report,
  List<StatsSectionStat> stats,
) {
  if (report.activeDays == 0 || report.targetCount == 0) {
    return 'Start with one small amal today.';
  }

  final strongest = stats
      .where((stat) => stat.progress > 0)
      .fold<StatsSectionStat?>(null, (best, stat) {
        if (best == null || stat.progress > best.progress) return stat;
        return best;
      });
  if (strongest != null && strongest.progress >= 0.5) {
    return 'Your strongest section ${_periodInsightRange(mode)} was ${strongest.type.label}.';
  }
  return 'You made progress on ${report.activeDays} ${report.activeDays == 1 ? 'day' : 'days'} ${_periodInsightRange(mode)}.';
}

String _periodInsightRange(StatsViewMode mode) {
  return switch (mode) {
    StatsViewMode.today => 'today',
    StatsViewMode.week => 'this week',
    StatsViewMode.month || StatsViewMode.calendar => 'this month',
  };
}

String _previousTooltip(StatsViewMode mode) {
  return switch (mode) {
    StatsViewMode.today => 'Previous day',
    StatsViewMode.week => 'Previous week',
    StatsViewMode.month || StatsViewMode.calendar => 'Previous month',
  };
}

String _nextTooltip(StatsViewMode mode) {
  return switch (mode) {
    StatsViewMode.today => 'Next day',
    StatsViewMode.week => 'Next week',
    StatsViewMode.month || StatsViewMode.calendar => 'Next month',
  };
}

DateTime _shiftMonth(DateTime date, int direction) {
  final targetMonth = DateTime(date.year, date.month + direction);
  final lastDay = DateTime(targetMonth.year, targetMonth.month + 1, 0).day;
  return DateTime(
    targetMonth.year,
    targetMonth.month,
    date.day.clamp(1, lastDay).toInt(),
  );
}

String _periodTitle(StatsViewMode mode, PeriodStatsReport report) {
  return switch (mode) {
    StatsViewMode.today => _dateLabel(report.startDate),
    StatsViewMode.week =>
      '${_dateLabel(report.startDate)} - ${_dateLabel(report.endDate)}',
    StatsViewMode.month ||
    StatsViewMode.calendar => _monthLabel(report.startDate),
  };
}

String _periodSubtitle(StatsViewMode mode) {
  return switch (mode) {
    StatsViewMode.today => 'A gentle look at this day',
    StatsViewMode.week => 'Your rhythm across the week',
    StatsViewMode.month => 'A calm monthly consistency view',
    StatsViewMode.calendar => 'Tap a day to reflect on it',
  };
}

String _encouragementFor(double progress) {
  if (progress >= 1) return 'A full day of steady care. May it continue.';
  if (progress >= 0.65) return 'A strong rhythm is forming. Keep it gentle.';
  if (progress > 0) return 'Every marked step counts. Continue with ease.';
  return 'Begin with one small amal. The day is still open.';
}

String _dateLabel(DateTime date) {
  return '${_monthName(date.month)} ${date.day}, ${date.year}';
}

String _monthLabel(DateTime date) {
  return '${_monthName(date.month)} ${date.year}';
}

String _monthName(int month) {
  return const [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ][month - 1];
}

String _targetLabel(double? target, String? unit) {
  if (target == null || target <= 0) return 'Open target';
  return _numberWithUnit(target, unit);
}

String _completedValueLabel(
  double value,
  String? unit,
  bool isCompleted, {
  required String fallbackUnit,
}) {
  if (unit == null || unit.isEmpty) {
    return isCompleted ? '1 $fallbackUnit' : '0 $fallbackUnit';
  }
  return _numberWithUnit(value, unit);
}

String _numberWithUnit(double value, String? unit) {
  final number = _compactNumber(value);
  final suffix = unit == null || unit.isEmpty ? '' : ' $unit';
  return '$number$suffix';
}

String _compactNumber(num value) {
  if (value % 1 == 0) return value.round().toString();
  return value.toStringAsFixed(1);
}

String _statusText(String? status) {
  if (status == null || status.isEmpty) return 'Not marked';
  return status.split('_').map(_titleCase).join(' ');
}

String _titleCase(String value) {
  if (value.isEmpty) return value;
  final words = value.replaceAll('_', ' ').split(' ');
  return words
      .where((word) => word.isNotEmpty)
      .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
      .join(' ');
}

double _ratio(num completed, num target) {
  if (target <= 0) return 0;
  return (completed / target).clamp(0.0, 1.0).toDouble();
}

bool _isSameDay(DateTime first, DateTime second) {
  return first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}

bool _isPrayerCompleted(DayPrayerRecord record) {
  if (record.isJumuah) {
    return record.jumuahStatus == 'prayed_jumuah' ||
        record.jumuahStatus == 'prayed_dhuhr_instead' ||
        record.jumuahStatus == 'excused';
  }
  return record.fardStatus == 'prayed' ||
      record.fardStatus == 'kaza' ||
      record.fardStatus == 'excused';
}

bool _isPrayerMissed(DayPrayerRecord record) {
  return record.isJumuah
      ? record.jumuahStatus == 'missed'
      : record.fardStatus == 'missed';
}

DayRecordStatus _progressStatus({
  required bool isCompleted,
  required bool isPartial,
  required DateTime? loggedAt,
}) {
  if (isCompleted) return DayRecordStatus.completed;
  if (isPartial) return DayRecordStatus.partial;
  if (loggedAt != null) return DayRecordStatus.partial;
  return DayRecordStatus.notMarked;
}
