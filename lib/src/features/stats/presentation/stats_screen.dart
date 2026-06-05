import 'package:islamic_amal_tracker_v2/core/sync/application/app_sync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl;


import '../../../core/database/database_enums.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../tracker/presentation/reflection/utils/reflection_note_helper.dart';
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
part 'widgets/day_detail/period_comparison_card.dart';
part 'widgets/charts/weekly_highlights_card.dart';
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
    final l10n = AppLocalizations.of(context);
    final mode = ref.watch(selectedStatsModeProvider);
    final selectedDate = ref.watch(selectedStatsDateProvider);
    final normalizedDate = AppDateUtils.dateOnly(selectedDate);
    final today = AppDateUtils.dateOnly(DateTime.now());
    final periodStats = ref.watch(
      statsPeriodProvider(
        StatsPeriodRequest(mode: mode, anchor: normalizedDate),
      ),
    );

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
      onRefresh: () async {
        await ref.read(appSyncServiceProvider).requestSync();
            ref.invalidate(statsPeriodProvider);
      },
      header: StatsScreenHeader(
        dateLabel: _dateLabel(normalizedDate, l10n),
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
            final isEmptyPeriod =
                !report.hasMeaningfulStatsData &&
                mode != StatsViewMode.calendar;

            return Column(
              children: [
                StatsDateNavigator(
                  report: report,
                  mode: mode,
                  onPrevious: () => shiftDate(-1),
                  onNext: () => shiftDate(1),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (isEmptyPeriod) ...[
                  const StatsEmptyState(),
                  const SizedBox(height: AppSpacing.lg),
                ] else ...[
                  StatsHeroSummaryCard(report: report, mode: mode),
                  const SizedBox(height: AppSpacing.lg),
                  StatsMainContent(
                    mode: mode,
                    report: report,
                    anchor: normalizedDate,
                    onSelectedDate: selectDate,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  StatsInsightCard(
                    message: _simpleInsight(mode, report, sectionStats, l10n),
                    icon: Icons.lightbulb_outline_rounded,
                    accent: tokens.reportsAccent,
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class StatsTodayContent extends ConsumerWidget {
  const StatsTodayContent({
    required this.report,
    required this.anchor,
    super.key,
  });
  final PeriodStatsReport report;
  final DateTime anchor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final sectionStats = statsSectionStats(context, report.days);
    final yesterdayStats = ref.watch(
      statsPeriodProvider(
        StatsPeriodRequest(
          mode: StatsViewMode.today,
          anchor: anchor.subtract(const Duration(days: 1)),
        ),
      ),
    );

    return Column(
      children: [
        yesterdayStats.when(
          data: (prevReport) => PeriodComparisonCard(
            currentProgress: report.overallProgress,
            previousProgress: prevReport.overallProgress,
            periodName: l10n.statsPeriodYesterday,
          ),
          loading: () => const SizedBox.shrink(),
          error: (_, _) => const SizedBox.shrink(),
        ),
        const SizedBox(height: AppSpacing.md),
        StatsQuickMetricStrip(stats: sectionStats),
      ],
    );
  }
}

class StatsWeekContent extends ConsumerWidget {
  const StatsWeekContent({
    required this.report,
    required this.anchor,
    super.key,
  });
  final PeriodStatsReport report;
  final DateTime anchor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final sectionStats = statsSectionStats(context, report.days);
    final previousWeekStats = ref.watch(
      statsPeriodProvider(
        StatsPeriodRequest(
          mode: StatsViewMode.week,
          anchor: anchor.subtract(const Duration(days: 7)),
        ),
      ),
    );

    return Column(
      children: [
        previousWeekStats.when(
          data: (prevReport) => PeriodComparisonCard(
            currentProgress: report.overallProgress,
            previousProgress: prevReport.overallProgress,
            periodName: l10n.statsPeriodPreviousWeek,
          ),
          loading: () => const SizedBox.shrink(),
          error: (_, _) => const SizedBox.shrink(),
        ),
        const SizedBox(height: AppSpacing.md),
        WeeklyProgressStrip(days: report.days),
        const SizedBox(height: AppSpacing.md),
        WeeklyHighlightsCard(days: report.days),
        const SizedBox(height: AppSpacing.md),
        StatsQuickMetricStrip(stats: sectionStats),
      ],
    );
  }
}

class StatsMonthContent extends ConsumerWidget {
  const StatsMonthContent({
    required this.report,
    required this.anchor,
    super.key,
  });
  final PeriodStatsReport report;
  final DateTime anchor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final sectionStats = statsSectionStats(context, report.days);
    final previousMonthStats = ref.watch(
      statsPeriodProvider(
        StatsPeriodRequest(
          mode: StatsViewMode.month,
          anchor: DateTime(anchor.year, anchor.month - 1),
        ),
      ),
    );

    return Column(
      children: [
        previousMonthStats.when(
          data: (prevReport) => PeriodComparisonCard(
            currentProgress: report.overallProgress,
            previousProgress: prevReport.overallProgress,
            periodName: l10n.statsPeriodPreviousMonth,
          ),
          loading: () => const SizedBox.shrink(),
          error: (_, _) => const SizedBox.shrink(),
        ),
        const SizedBox(height: AppSpacing.md),
        MonthlyActivityStrip(days: report.days),
        const SizedBox(height: AppSpacing.md),
        SectionProgressBreakdown(stats: sectionStats),
      ],
    );
  }
}

class StatsCalendarContent extends ConsumerWidget {
  const StatsCalendarContent({
    required this.report,
    required this.anchor,
    required this.onSelectedDate,
    super.key,
  });
  final PeriodStatsReport report;
  final DateTime anchor;
  final ValueChanged<DateTime> onSelectedDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visibleMonth = DateTime(anchor.year, anchor.month);

    return StatsCalendarView(
      visibleMonth: visibleMonth,
      selectedDate: anchor,
      days: report.days,
      onSelected: (date) {
        onSelectedDate(date);
        _showDayDetailModal(context, date);
      },
    );
  }
}

class StatsMainContent extends ConsumerWidget {
  const StatsMainContent({
    required this.mode,
    required this.report,
    required this.anchor,
    required this.onSelectedDate,
    super.key,
  });

  final StatsViewMode mode;
  final PeriodStatsReport report;
  final DateTime anchor;
  final ValueChanged<DateTime> onSelectedDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (mode) {
      StatsViewMode.today => StatsTodayContent(report: report, anchor: anchor),
      StatsViewMode.week => StatsWeekContent(report: report, anchor: anchor),
      StatsViewMode.month => StatsMonthContent(report: report, anchor: anchor),
      StatsViewMode.calendar => StatsCalendarContent(
        report: report,
        anchor: anchor,
        onSelectedDate: onSelectedDate,
      ),
    };
  }
}

String _heroTitle(StatsViewMode mode, AppLocalizations l10n) {
  return switch (mode) {
    StatsViewMode.today => l10n.statsHeroTodayTitle,
    StatsViewMode.week => l10n.statsHeroWeekTitle,
    StatsViewMode.month => l10n.statsHeroMonthTitle,
    StatsViewMode.calendar => l10n.statsCalendarProgress,
  };
}

String _heroSubtitle(
  StatsViewMode mode,
  PeriodStatsReport report,
  AppLocalizations l10n,
) {
  return switch (mode) {
    StatsViewMode.today => l10n.statsTargetsCompleted(
      report.completedCount,
      report.targetCount,
    ),
    StatsViewMode.week => l10n.statsActiveDaysOutOf(
      report.activeDays,
      report.totalDays,
    ),
    StatsViewMode.month => l10n.statsProgressDays(
      report.activeDays,
      l10n.statsPeriodThisMonth,
    ),
    StatsViewMode.calendar => l10n.statsActiveDaysThisMonth(report.activeDays),
  };
}

String _heroMessage(
  StatsViewMode mode,
  PeriodStatsReport report,
  AppLocalizations l10n,
) {
  final encouragement = _encouragementFor(report.overallProgress, l10n);
  return switch (mode) {
    StatsViewMode.today => l10n.statsProgressCompletedPercent(
      report.progressPercent,
      encouragement,
    ),
    StatsViewMode.week => l10n.statsCurrentStreakDays(
      report.currentStreak,
      encouragement,
    ),
    StatsViewMode.month => l10n.statsBestStreakDays(
      report.bestStreak,
      encouragement,
    ),
    StatsViewMode.calendar => encouragement,
  };
}

String _simpleInsight(
  StatsViewMode mode,
  PeriodStatsReport report,
  List<StatsSectionStat> stats,
  AppLocalizations l10n,
) {
  if (report.activeDays == 0 || report.targetCount == 0) {
    return l10n.statsStartSmallToday;
  }

  final strongest = stats
      .where((stat) => stat.progress > 0)
      .fold<StatsSectionStat?>(null, (best, stat) {
        if (best == null || stat.progress > best.progress) return stat;
        return best;
      });
  if (strongest != null && strongest.progress >= 0.5) {
    return l10n.statsStrongestSection(
      _periodInsightRange(mode, l10n),
      strongest.type.label(l10n),
    );
  }
  return l10n.statsProgressDays(
    report.activeDays,
    _periodInsightRange(mode, l10n),
  );
}

String _periodInsightRange(StatsViewMode mode, AppLocalizations l10n) {
  return switch (mode) {
    StatsViewMode.today => l10n.statsPeriodToday,
    StatsViewMode.week => l10n.statsPeriodThisWeek,
    StatsViewMode.month || StatsViewMode.calendar => l10n.statsPeriodThisMonth,
  };
}

String _previousTooltip(StatsViewMode mode, AppLocalizations l10n) {
  return switch (mode) {
    StatsViewMode.today => l10n.statsPreviousDay,
    StatsViewMode.week => l10n.statsPreviousWeek,
    StatsViewMode.month || StatsViewMode.calendar => l10n.statsPreviousMonth,
  };
}

String _nextTooltip(StatsViewMode mode, AppLocalizations l10n) {
  return switch (mode) {
    StatsViewMode.today => l10n.statsNextDay,
    StatsViewMode.week => l10n.statsNextWeek,
    StatsViewMode.month || StatsViewMode.calendar => l10n.statsNextMonth,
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

String _periodTitle(
  StatsViewMode mode,
  PeriodStatsReport report,
  AppLocalizations l10n,
) {
  return switch (mode) {
    StatsViewMode.today => _dateLabel(report.startDate, l10n),
    StatsViewMode.week =>
      '${_dateLabel(report.startDate, l10n)} - ${_dateLabel(report.endDate, l10n)}',
    StatsViewMode.month ||
    StatsViewMode.calendar => _monthLabel(report.startDate, l10n),
  };
}

String _periodSubtitle(StatsViewMode mode, AppLocalizations l10n) {
  return switch (mode) {
    StatsViewMode.today => l10n.statsGentleDayLook,
    StatsViewMode.week => l10n.statsWeeklyRhythm,
    StatsViewMode.month => l10n.statsMonthlySubtitle,
    StatsViewMode.calendar => l10n.statsCalendarSubtitle,
  };
}

String _encouragementFor(double progress, AppLocalizations l10n) {
  if (progress >= 1) return l10n.statsEncouragementPerfect;
  if (progress >= 0.65) return l10n.statsEncouragementStrong;
  if (progress > 0) return l10n.statsEncouragementPartial;
  return l10n.statsEncouragementStartSmall;
}

String _dateLabel(DateTime date, AppLocalizations l10n) {
  return intl.DateFormat.yMMMMd(l10n.localeName).format(date);
}

String _monthLabel(DateTime date, AppLocalizations l10n) {
  return intl.DateFormat.yMMMM(l10n.localeName).format(date);
}

String _weekdayShort(DateTime date, AppLocalizations l10n) {
  return intl.DateFormat('EEEEE', l10n.localeName).format(date);
}

String _targetLabel(double? target, String? unit, AppLocalizations l10n) {
  if (target == null || target <= 0) return l10n.statsOpenTarget;
  return _numberWithUnit(target, unit, l10n);
}

String _completedValueLabel(
  double value,
  String? unit,
  bool isCompleted, {
  required String fallbackUnit,
  required AppLocalizations l10n,
}) {
  if (unit == null || unit.isEmpty) {
    return isCompleted ? '1 $fallbackUnit' : '0 $fallbackUnit';
  }
  return _numberWithUnit(value, unit, l10n);
}

String _numberWithUnit(num value, String? unit, AppLocalizations l10n) {
  final number = _compactNumber(value);
  final suffix = unit == null || unit.isEmpty
      ? ''
      : ' ${_localizedUnit(unit, l10n)}';
  return '$number$suffix';
}

String _compactNumber(num value) {
  if (value % 1 == 0) return value.round().toString();
  return value.toStringAsFixed(1);
}

String _localizedUnit(String unit, AppLocalizations l10n) {
  return switch (unit) {
    'pages' => l10n.pages,
    'minutes' => l10n.minutes,
    'ayah' => l10n.ayah,
    'surah' => l10n.surah,
    'juz' => l10n.juz,
    'chapters' => l10n.chapters,
    'hadith_count' => l10n.hadithCount,
    'times' || 'count' => l10n.statsTimesUnit,
    _ => unit,
  };
}

String _statusText(String? status, AppLocalizations l10n) {
  return switch (status) {
    null || '' || 'not_marked' => l10n.statsNotMarked,
    'prayed' => l10n.prayed,
    'kaza' => l10n.kaza,
    'missed' => l10n.missed,
    'excused' => l10n.excused,
    'on_time' => l10n.onTime,
    'late_within_time' => l10n.late,
    'not_applicable' => l10n.notApplicable,
    'congregation' => l10n.congregation,
    'alone' => l10n.alone,
    'prayed_jumuah' => l10n.jumuahWithCongregation,
    'prayed_dhuhr_instead' => l10n.dhuhrPrayedInstead,
    'completed' => l10n.statsCompleted,
    'partial' => l10n.statsPartial,
    'empty' => l10n.statsEmpty,
    'clean_day' => l10n.cleanDay,
    'resisted' => l10n.resisted,
    'struggled' => l10n.struggled,
    'repented' => l10n.repented,
    'needs_reflection' => l10n.needsReflection,
    'overcome' || 'overcame' || 'is_overcome' => l10n.statsOvercome,
    _ => _titleCase(status),
  };
}

String _prayerNameLabel(String prayerName, AppLocalizations l10n) {
  return switch (prayerName) {
    'fajr' => l10n.fajr,
    'dhuhr' => l10n.dhuhr,
    'asr' => l10n.asr,
    'maghrib' => l10n.maghrib,
    'isha' => l10n.isha,
    _ => _titleCase(prayerName),
  };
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
    return record.jumuahStatus == JumuahStatus.prayedJumuah.value ||
        record.jumuahStatus == JumuahStatus.prayedDhuhrInstead.value ||
        record.jumuahStatus == JumuahStatus.excused.value;
  }
  return record.fardStatus == FardStatus.prayed.value ||
      record.fardStatus == FardStatus.kaza.value ||
      record.fardStatus == FardStatus.excused.value;
}

bool _isPrayerMissed(DayPrayerRecord record) {
  return record.isJumuah
      ? record.jumuahStatus == JumuahStatus.missed.value
      : record.fardStatus == FardStatus.missed.value;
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
