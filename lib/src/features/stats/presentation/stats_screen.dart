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
    final mode = ref.watch(selectedStatsModeControllerProvider);
    final selectedDate = ref.watch(selectedStatsDateControllerProvider);
    final normalizedDate = AppDateUtils.dateOnly(selectedDate);
    final visibleMonth = DateTime(normalizedDate.year, normalizedDate.month);
    final today = AppDateUtils.dateOnly(DateTime.now());
    final todayStats = ref.watch(
      statsPeriodProvider(
        StatsPeriodRequest(mode: StatsViewMode.daily, anchor: today),
      ),
    );
    final periodStats = ref.watch(
      statsPeriodProvider(
        StatsPeriodRequest(mode: mode, anchor: normalizedDate),
      ),
    );
    final dayDetail = ref.watch(statsDayDetailProvider(normalizedDate));

    void selectDate(DateTime date) {
      ref.read(selectedStatsDateControllerProvider.notifier).select(date);
    }

    void shiftDate(int direction) {
      final shifted = switch (mode) {
        StatsViewMode.daily => normalizedDate.add(Duration(days: direction)),
        StatsViewMode.weekly => normalizedDate.add(
          Duration(days: DateTime.daysPerWeek * direction),
        ),
        StatsViewMode.monthly || StatsViewMode.calendar => DateTime(
          normalizedDate.year,
          normalizedDate.month + direction,
          normalizedDate.day,
        ),
      };
      selectDate(shifted);
    }

    return PremiumPageScaffold(
      header: StatsScreenHeader(
        onTodayPressed: () {
          ref
              .read(selectedStatsModeControllerProvider.notifier)
              .select(StatsViewMode.daily);
          selectDate(today);
        },
      ),
      children: [
        todayStats.when(
          loading: () => PremiumLoadingCard(accentColor: tokens.reportsAccent),
          error: (error, _) => PremiumErrorCard(message: error.toString()),
          data: (report) => StatsHeroSummaryCard(report: report),
        ),
        const SizedBox(height: AppSpacing.lg),
        StatsPeriodSwitcher(
          value: mode,
          onChanged: (value) {
            ref
                .read(selectedStatsModeControllerProvider.notifier)
                .select(value);
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        if (mode == StatsViewMode.calendar)
          StatsCalendarView(
            visibleMonth: visibleMonth,
            selectedDate: normalizedDate,
            days: ref.watch(statsCalendarMonthProvider(visibleMonth)),
            onPreviousMonth: () {
              selectDate(DateTime(visibleMonth.year, visibleMonth.month - 1));
            },
            onNextMonth: () {
              selectDate(DateTime(visibleMonth.year, visibleMonth.month + 1));
            },
            onSelected: selectDate,
          )
        else
          periodStats.when(
            loading: () =>
                PremiumLoadingCard(accentColor: tokens.reportsAccent),
            error: (error, _) => PremiumErrorCard(message: error.toString()),
            data: (report) => StatsDateNavigator(
              report: report,
              mode: mode,
              onPrevious: () => shiftDate(-1),
              onNext: () => shiftDate(1),
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
        dayDetail.when(
          loading: () => PremiumLoadingCard(accentColor: tokens.reportsAccent),
          error: (error, _) => PremiumErrorCard(message: error.toString()),
          data: (report) => DayDetailSheet(report: report),
        ),
      ],
    );
  }
}

String _periodTitle(StatsViewMode mode, PeriodStatsReport report) {
  return switch (mode) {
    StatsViewMode.daily => _dateLabel(report.startDate),
    StatsViewMode.weekly =>
      '${_dateLabel(report.startDate)} - ${_dateLabel(report.endDate)}',
    StatsViewMode.monthly ||
    StatsViewMode.calendar => _monthLabel(report.startDate),
  };
}

String _periodSubtitle(StatsViewMode mode) {
  return switch (mode) {
    StatsViewMode.daily => 'A gentle look at this day',
    StatsViewMode.weekly => 'Your rhythm across the week',
    StatsViewMode.monthly => 'A calm monthly consistency view',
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
