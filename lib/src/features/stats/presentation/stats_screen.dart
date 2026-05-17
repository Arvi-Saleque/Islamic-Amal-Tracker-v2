import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../data/stats_models.dart';
import '../data/stats_repository_provider.dart';

enum StatsViewMode { daily, weekly, monthly, calendar }

final _periodStatsProvider = FutureProvider.autoDispose
    .family<PeriodStatsReport, _StatsPeriodRequest>((ref, request) async {
      await ref.watch(statsSnapshotBackfillProvider.future);
      final repository = ref.watch(periodStatsRepositoryProvider);
      return switch (request.mode) {
        StatsViewMode.daily => repository.loadDaily(request.anchor),
        StatsViewMode.weekly => repository.loadWeekly(request.anchor),
        StatsViewMode.monthly => repository.loadMonthly(request.anchor),
        StatsViewMode.calendar => repository.loadMonthly(request.anchor),
      };
    });

final _calendarMonthProvider = FutureProvider.autoDispose
    .family<List<CalendarDaySummary>, DateTime>((ref, month) async {
      await ref.watch(statsSnapshotBackfillProvider.future);
      return ref
          .watch(calendarStatsRepositoryProvider)
          .loadCalendarMonth(month);
    });

final _dayDetailProvider = FutureProvider.autoDispose
    .family<DayDetailReport, DateTime>((ref, day) async {
      await ref.watch(statsSnapshotBackfillProvider.future);
      return ref.watch(dayDetailRepositoryProvider).loadDay(day);
    });

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  StatsViewMode _mode = StatsViewMode.daily;
  late DateTime _selectedDate;
  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();
    final today = AppDateUtils.dateOnly(DateTime.now());
    _selectedDate = today;
    _visibleMonth = DateTime(today.year, today.month);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final accent = tokens.reportsAccent;
    final today = AppDateUtils.dateOnly(DateTime.now());
    final selectedDay = AppDateUtils.dateOnly(_selectedDate);
    final todayStats = ref.watch(
      _periodStatsProvider(
        _StatsPeriodRequest(mode: StatsViewMode.daily, anchor: today),
      ),
    );
    final periodStats = ref.watch(
      _periodStatsProvider(
        _StatsPeriodRequest(mode: _mode, anchor: selectedDay),
      ),
    );
    final dayDetail = ref.watch(_dayDetailProvider(selectedDay));

    return PremiumPageScaffold(
      header: PremiumScreenHeader(
        title: 'Stats & Progress',
        subtitle: 'A calm view of your daily rhythm and steady worship habits.',
        icon: Icons.query_stats_rounded,
        accent: accent,
        trailing: PremiumCircleIconButton(
          icon: Icons.today_rounded,
          tooltip: 'Today',
          color: accent,
          onPressed: () {
            setState(() {
              _selectedDate = today;
              _visibleMonth = DateTime(today.year, today.month);
              _mode = StatsViewMode.daily;
            });
          },
        ),
      ),
      children: [
        todayStats.when(
          loading: () => PremiumLoadingCard(accentColor: accent),
          error: (error, _) => PremiumErrorCard(message: error.toString()),
          data: (report) => _TodayProgressCard(report: report),
        ),
        const SizedBox(height: AppSpacing.lg),
        _StatsModeSelector(
          value: _mode,
          onChanged: (mode) => setState(() => _mode = mode),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (_mode == StatsViewMode.calendar)
          _CalendarPanel(
            visibleMonth: _visibleMonth,
            selectedDate: selectedDay,
            days: ref.watch(_calendarMonthProvider(_visibleMonth)),
            onPreviousMonth: () {
              setState(() {
                _visibleMonth = DateTime(
                  _visibleMonth.year,
                  _visibleMonth.month - 1,
                );
              });
            },
            onNextMonth: () {
              setState(() {
                _visibleMonth = DateTime(
                  _visibleMonth.year,
                  _visibleMonth.month + 1,
                );
              });
            },
            onSelected: (date) => setState(() {
              _selectedDate = AppDateUtils.dateOnly(date);
            }),
          )
        else
          periodStats.when(
            loading: () => PremiumLoadingCard(accentColor: accent),
            error: (error, _) => PremiumErrorCard(message: error.toString()),
            data: (report) => _PeriodOverview(
              report: report,
              mode: _mode,
              selectedDate: selectedDay,
              onPrevious: () => _shiftSelectedDate(-1),
              onNext: () => _shiftSelectedDate(1),
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
        dayDetail.when(
          loading: () => PremiumLoadingCard(accentColor: accent),
          error: (error, _) => PremiumErrorCard(message: error.toString()),
          data: (report) => _SelectedDayDetails(report: report),
        ),
      ],
    );
  }

  void _shiftSelectedDate(int direction) {
    setState(() {
      _selectedDate = switch (_mode) {
        StatsViewMode.daily => _selectedDate.add(Duration(days: direction)),
        StatsViewMode.weekly => _selectedDate.add(
          Duration(days: 7 * direction),
        ),
        StatsViewMode.monthly || StatsViewMode.calendar => DateTime(
          _selectedDate.year,
          _selectedDate.month + direction,
          _selectedDate.day,
        ),
      };
      _visibleMonth = DateTime(_selectedDate.year, _selectedDate.month);
    });
  }
}

class _StatsPeriodRequest {
  _StatsPeriodRequest({required this.mode, required DateTime anchor})
    : anchor = AppDateUtils.dateOnly(anchor);

  final StatsViewMode mode;
  final DateTime anchor;

  @override
  bool operator ==(Object other) {
    return other is _StatsPeriodRequest &&
        other.mode == mode &&
        other.anchor == anchor;
  }

  @override
  int get hashCode => Object.hash(mode, anchor);
}

class _StatsModeSelector extends StatelessWidget {
  const _StatsModeSelector({required this.value, required this.onChanged});

  final StatsViewMode value;
  final ValueChanged<StatsViewMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return PremiumSegmentedControl<StatsViewMode>(
      value: value,
      accent: tokens.reportsAccent,
      onChanged: onChanged,
      options: const [
        PremiumSegmentedOption(
          value: StatsViewMode.daily,
          label: 'Daily',
          icon: Icons.today_outlined,
        ),
        PremiumSegmentedOption(
          value: StatsViewMode.weekly,
          label: 'Weekly',
          icon: Icons.view_week_outlined,
        ),
        PremiumSegmentedOption(
          value: StatsViewMode.monthly,
          label: 'Monthly',
          icon: Icons.calendar_view_month_outlined,
        ),
        PremiumSegmentedOption(
          value: StatsViewMode.calendar,
          label: 'Calendar',
          icon: Icons.event_note_outlined,
        ),
      ],
    );
  }
}

class _TodayProgressCard extends StatelessWidget {
  const _TodayProgressCard({required this.report});

  final PeriodStatsReport report;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return PremiumCard(
      accent: tokens.reportsAccent,
      glow: true,
      child: Stack(
        children: [
          PositionedDirectional(
            top: -28,
            end: -18,
            child: Icon(
              Icons.mosque_rounded,
              size: 132,
              color: tokens.reportsAccent.withValues(alpha: 0.05),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PremiumRoundIconBadge(
                      icon: Icons.auto_graph_rounded,
                      accent: tokens.reportsAccent,
                      size: AppIconSizes.summary,
                      iconSize: AppIconSizes.lg,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      "Today's progress",
                      style: textTheme.headlineSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _dateLabel(report.startDate),
                      style: textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                        height: AppLineHeights.normal,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      _encouragementFor(report.overallProgress),
                      style: textTheme.titleSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                        height: AppLineHeights.normal,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        _SoftMetricTile(
                          icon: Icons.done_all_rounded,
                          label: 'Done',
                          value: report.completedCount.toString(),
                          accent: tokens.successColor,
                        ),
                        _SoftMetricTile(
                          icon: Icons.spa_outlined,
                          label: 'Partial',
                          value: report.partialCount.toString(),
                          accent: tokens.warningColor,
                        ),
                        _SoftMetricTile(
                          icon: Icons.nights_stay_outlined,
                          label: 'Open',
                          value: (report.targetCount - report.completedCount)
                              .clamp(0, report.targetCount)
                              .toString(),
                          accent: tokens.textMuted,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              _ProgressRing(
                progress: report.overallProgress,
                accent: tokens.reportsAccent,
                label: '${report.progressPercent}%',
                caption: '${report.completedCount}/${report.targetCount}',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProgressRing extends StatelessWidget {
  const _ProgressRing({
    required this.progress,
    required this.accent,
    required this.label,
    required this.caption,
    this.size = 108,
  });

  final double progress;
  final Color accent;
  final String label;
  final String caption;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.square(
            dimension: size,
            child: CircularProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              color: accent,
              backgroundColor: tokens.progressTrack,
              strokeWidth: 10,
              strokeCap: StrokeCap.round,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: textTheme.titleLarge?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                caption,
                style: textTheme.labelMedium?.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SoftMetricTile extends StatelessWidget {
  const _SoftMetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: accent, size: AppIconSizes.option),
            const SizedBox(width: AppSpacing.sm),
            Text(
              value,
              style: textTheme.labelLarge?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: textTheme.labelMedium?.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodOverview extends StatelessWidget {
  const _PeriodOverview({
    required this.report,
    required this.mode,
    required this.selectedDate,
    required this.onPrevious,
    required this.onNext,
  });

  final PeriodStatsReport report;
  final StatsViewMode mode;
  final DateTime selectedDate;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final sectionStats = _sectionStats(context, report.days);

    return Column(
      children: [
        PremiumCard(
          accent: tokens.reportsAccent,
          child: Stack(
            children: [
              PositionedDirectional(
                bottom: -24,
                end: -16,
                child: Icon(
                  Icons.spa_rounded,
                  color: tokens.reportsAccent.withValues(alpha: 0.05),
                  size: 112,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      PremiumCircleIconButton(
                        icon: Icons.chevron_left_rounded,
                        tooltip: 'Previous',
                        color: tokens.reportsAccent,
                        onPressed: onPrevious,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              _periodTitle(mode, report),
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    color: tokens.textPrimary,
                                    fontWeight: FontWeight.w900,
                                  ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              _periodSubtitle(mode),
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: tokens.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      PremiumCircleIconButton(
                        icon: Icons.chevron_right_rounded,
                        tooltip: 'Next',
                        color: tokens.reportsAccent,
                        onPressed: onNext,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      _ProgressRing(
                        progress: report.overallProgress,
                        accent: tokens.reportsAccent,
                        label: '${report.progressPercent}%',
                        caption:
                            '${report.completedCount}/${report.targetCount}',
                        size: 86,
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _encouragementFor(report.overallProgress),
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(
                                    color: tokens.textPrimary,
                                    fontWeight: FontWeight.w800,
                                    height: AppLineHeights.normal,
                                  ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            PremiumProgressBar(
                              progress: report.overallProgress,
                              accent: tokens.reportsAccent,
                              height: 12,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      PremiumMetricChip(
                        icon: Icons.local_fire_department_outlined,
                        label: 'Current streak',
                        value: report.currentStreak.toString(),
                        accent: tokens.warningColor,
                      ),
                      PremiumMetricChip(
                        icon: Icons.emoji_events_outlined,
                        label: 'Best streak',
                        value: report.bestStreak.toString(),
                        accent: tokens.successColor,
                      ),
                      PremiumMetricChip(
                        icon: Icons.calendar_today_outlined,
                        label: 'Active days',
                        value: '${report.activeDays}/${report.totalDays}',
                        accent: tokens.infoColor,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _SectionProgressGrid(stats: sectionStats),
      ],
    );
  }
}

String _periodSubtitle(StatsViewMode mode) {
  return switch (mode) {
    StatsViewMode.daily => 'A gentle look at this day',
    StatsViewMode.weekly => 'Your rhythm across the week',
    StatsViewMode.monthly => 'A calm monthly consistency view',
    StatsViewMode.calendar => 'Tap a day to reflect on it',
  };
}

class _CalendarPanel extends StatelessWidget {
  const _CalendarPanel({
    required this.visibleMonth,
    required this.selectedDate,
    required this.days,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onSelected,
  });

  final DateTime visibleMonth;
  final DateTime selectedDate;
  final AsyncValue<List<CalendarDaySummary>> days;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return PremiumCard(
      accent: tokens.reportsAccent,
      child: Column(
        children: [
          Row(
            children: [
              PremiumCircleIconButton(
                icon: Icons.chevron_left_rounded,
                tooltip: 'Previous month',
                color: tokens.reportsAccent,
                onPressed: onPreviousMonth,
              ),
              Expanded(
                child: Text(
                  _monthLabel(visibleMonth),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              PremiumCircleIconButton(
                icon: Icons.chevron_right_rounded,
                tooltip: 'Next month',
                color: tokens.reportsAccent,
                onPressed: onNextMonth,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const _WeekdayHeader(),
          const SizedBox(height: AppSpacing.sm),
          days.when(
            loading: () => const _InlineLoading(),
            error: (error, _) => _InlineError(message: error.toString()),
            data: (summaries) => _CalendarGrid(
              visibleMonth: visibleMonth,
              selectedDate: selectedDate,
              days: summaries,
              onSelected: onSelected,
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineLoading extends StatelessWidget {
  const _InlineLoading();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
      child: Center(
        child: SizedBox(
          width: AppIconSizes.action,
          height: AppIconSizes.action,
          child: CircularProgressIndicator(
            color: tokens.reportsAccent,
            strokeWidth: 3,
          ),
        ),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: tokens.dangerColor),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekdayHeader extends StatelessWidget {
  const _WeekdayHeader();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Row(
      children: [
        for (final day in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
          Expanded(
            child: Text(
              day,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: tokens.textMuted,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
      ],
    );
  }
}

class _CalendarGrid extends StatelessWidget {
  const _CalendarGrid({
    required this.visibleMonth,
    required this.selectedDate,
    required this.days,
    required this.onSelected,
  });

  final DateTime visibleMonth;
  final DateTime selectedDate;
  final List<CalendarDaySummary> days;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: DateTime.daysPerWeek,
        mainAxisSpacing: AppSpacing.sm,
        crossAxisSpacing: AppSpacing.sm,
      ),
      itemCount: days.length,
      itemBuilder: (context, index) {
        final summary = days[index];
        return _CalendarDayCell(
          summary: summary,
          inCurrentMonth: summary.date.month == visibleMonth.month,
          selected: _isSameDay(summary.date, selectedDate),
          onTap: () => onSelected(summary.date),
        );
      },
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  const _CalendarDayCell({
    required this.summary,
    required this.inCurrentMonth,
    required this.selected,
    required this.onTap,
  });

  final CalendarDaySummary summary;
  final bool inCurrentMonth;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final accent = _dayAccent(tokens, summary);
    final textTheme = Theme.of(context).textTheme;
    final heatAlpha = _calendarHeatAlpha(summary);

    return Material(
      color: tokens.cardBackground.withValues(alpha: 0),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(AppSpacing.xs),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.18)
                : Color.alphaBlend(
                    accent.withValues(alpha: heatAlpha),
                    tokens.cardBackgroundSoft.withValues(
                      alpha: inCurrentMonth ? 0.86 : 0.36,
                    ),
                  ),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: selected
                  ? accent
                  : accent.withValues(
                      alpha: summary.hasAnyRecord ? 0.26 : 0.08,
                    ),
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: tokens.shadowColor.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                summary.date.day.toString(),
                style: textTheme.labelLarge?.copyWith(
                  color: inCurrentMonth ? tokens.textPrimary : tokens.textMuted,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Container(
                width: 18,
                height: 5,
                decoration: BoxDecoration(
                  color: accent.withValues(
                    alpha: summary.hasAnyRecord ? 0.72 : 0.18,
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionProgressGrid extends StatelessWidget {
  const _SectionProgressGrid({required this.stats});

  final List<_SectionStat> stats;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 620;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: stats.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isWide ? 3 : 2,
            mainAxisSpacing: AppSpacing.md,
            crossAxisSpacing: AppSpacing.md,
            childAspectRatio: isWide ? 1.7 : 1.16,
          ),
          itemBuilder: (context, index) {
            return _SectionStatCard(stat: stats[index]);
          },
        );
      },
    );
  }
}

class _SectionStatCard extends StatelessWidget {
  const _SectionStatCard({required this.stat});

  final _SectionStat stat;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return PremiumCard(
      accent: stat.accent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PremiumRoundIconBadge(
                icon: stat.icon,
                accent: stat.accent,
                size: AppIconSizes.action,
                iconSize: AppIconSizes.md,
              ),
              const Spacer(),
              _MiniValuePill(
                label: '${(stat.progress * 100).round()}%',
                icon: Icons.trending_up_rounded,
                accent: stat.accent,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            stat.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleSmall?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          PremiumProgressBar(progress: stat.progress, accent: stat.accent),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: _TinyInfoBlock(
                  label: 'Done',
                  value: stat.completedLabel,
                  accent: stat.accent,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _TinyInfoBlock(
                  label: 'Target',
                  value: stat.targetLabel,
                  accent: tokens.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TinyInfoBlock extends StatelessWidget {
  const _TinyInfoBlock({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: accent.withValues(alpha: 0.12)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelLarge?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniValuePill extends StatelessWidget {
  const _MiniValuePill({
    required this.label,
    required this.icon,
    required this.accent,
  });

  final String label;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(tokens.pillRadius),
        border: Border.all(color: accent.withValues(alpha: 0.18)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: AppIconSizes.xs, color: accent),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectedDayDetails extends StatelessWidget {
  const _SelectedDayDetails({required this.report});

  final DayDetailReport report;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PremiumProgressCard(
          title: _dateLabel(report.date),
          subtitle: 'Selected day detail',
          icon: Icons.fact_check_outlined,
          accent: tokens.reportsAccent,
          progress: report.summary.overallProgress,
          valueLabel: report.summary.statusCode.replaceAll('_', ' '),
          heroValue: report.summary.progressPercent.toString(),
          heroSuffix: '%',
          heroLabel:
              '${report.summary.completedCount} of ${report.summary.targetCount} completed',
          metrics: [
            PremiumMetricChip(
              icon: Icons.timelapse_rounded,
              label: 'Partial',
              value: report.summary.partialCount.toString(),
              accent: tokens.warningColor,
            ),
            PremiumMetricChip(
              icon: Icons.close_rounded,
              label: 'Missed',
              value: report.summary.missedCount.toString(),
              accent: tokens.dangerColor,
            ),
            PremiumMetricChip(
              icon: Icons.radio_button_unchecked_rounded,
              label: 'Not marked',
              value: report.summary.notMarkedCount.toString(),
              accent: tokens.textMuted,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        _DetailSection(
          title: 'Prayer',
          icon: Icons.mosque_outlined,
          accent: tokens.prayerAccent,
          children: [
            for (final record in report.prayers)
              _PrayerDetailRow(record: record),
          ],
        ),
        _DetailSection(
          title: 'Daily Amal',
          icon: Icons.checklist_outlined,
          accent: tokens.amalAccent,
          children: [
            for (final record in report.amals)
              _ProgressDetailRow(
                title: record.title,
                targetLabel: _targetLabel(record.targetValue, record.unit),
                completedLabel: _completedValueLabel(
                  record.completedValue,
                  record.unit,
                  record.isCompleted,
                  fallbackUnit: 'done',
                ),
                progress: record.progress,
                status: _progressStatus(
                  isCompleted: record.isCompleted,
                  isPartial: record.isPartial,
                  loggedAt: record.loggedAt,
                ),
                accent: tokens.amalAccent,
              ),
          ],
        ),
        _DetailSection(
          title: 'Dhikr',
          icon: Icons.repeat_outlined,
          accent: tokens.dhikrAccent,
          children: [
            for (final record in report.dhikrs)
              _ProgressDetailRow(
                title: record.title,
                targetLabel: record.targetCount == null
                    ? 'Open target'
                    : '${record.targetCount} ${record.unit}',
                completedLabel: '${record.completedCount} ${record.unit}',
                progress: record.progress,
                status: _progressStatus(
                  isCompleted: record.isCompleted,
                  isPartial: record.isPartial,
                  loggedAt: record.loggedAt,
                ),
                accent: tokens.dhikrAccent,
              ),
          ],
        ),
        _DetailSection(
          title: 'Reading',
          icon: Icons.auto_stories_outlined,
          accent: tokens.readingAccent,
          children: [
            for (final record in report.readings)
              _ProgressDetailRow(
                title: record.title,
                targetLabel: _targetLabel(record.targetValue, record.unit),
                completedLabel: _numberWithUnit(
                  record.completedValue,
                  record.unit,
                ),
                progress: record.progress,
                status: _progressStatus(
                  isCompleted: record.isCompleted,
                  isPartial: record.isPartial,
                  loggedAt: record.loggedAt,
                ),
                accent: tokens.readingAccent,
              ),
          ],
        ),
        _DetailSection(
          title: 'Reflection',
          icon: Icons.shield_outlined,
          accent: tokens.reflectionAccent,
          privacyNote: 'Private reflection notes are not shown here.',
          children: [
            for (final record in report.reflections)
              _ReflectionDetailRow(record: record),
          ],
        ),
        _DetailSection(
          title: 'Kaza',
          icon: Icons.history_rounded,
          accent: tokens.warningColor,
          children: report.kazaLogs.isEmpty
              ? const [_EmptyDetailRow(message: 'No kaza record for this day.')]
              : [
                  for (final record in report.kazaLogs)
                    _ProgressDetailRow(
                      title: _titleCase(record.prayerName),
                      targetLabel: record.targetCount == null
                          ? 'No daily target'
                          : '${record.targetCount} prayers',
                      completedLabel: '${record.completedCount} prayers',
                      progress:
                          record.targetCount == null || record.targetCount! <= 0
                          ? (record.completedCount > 0 ? 1 : 0)
                          : (record.completedCount / record.targetCount!).clamp(
                              0.0,
                              1.0,
                            ),
                      status: record.completedCount > 0
                          ? _DetailStatus.completed
                          : _DetailStatus.empty,
                      accent: tokens.warningColor,
                    ),
                ],
        ),
      ],
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({
    required this.title,
    required this.icon,
    required this.accent,
    required this.children,
    this.privacyNote,
  });

  final String title;
  final IconData icon;
  final Color accent;
  final List<Widget> children;
  final String? privacyNote;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final visibleChildren = children.isEmpty
        ? const [_EmptyDetailRow(message: 'Nothing targeted for this day.')]
        : children;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: PremiumCard(
        accent: accent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PremiumRoundIconBadge(
                  icon: icon,
                  accent: accent,
                  size: AppIconSizes.action,
                  iconSize: AppIconSizes.md,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            if (privacyNote != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                privacyNote!,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            for (var i = 0; i < visibleChildren.length; i++) ...[
              if (i > 0) Divider(color: tokens.dividerColor),
              visibleChildren[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _ProgressDetailRow extends StatelessWidget {
  const _ProgressDetailRow({
    required this.title,
    required this.targetLabel,
    required this.completedLabel,
    required this.progress,
    required this.status,
    required this.accent,
  });

  final String title;
  final String targetLabel;
  final String completedLabel;
  final double progress;
  final _DetailStatus status;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _StatusPill(status: status),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _TinyInfoBlock(
                  label: 'Target',
                  value: targetLabel,
                  accent: tokens.textMuted,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _TinyInfoBlock(
                  label: 'Completed',
                  value: completedLabel,
                  accent: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: PremiumProgressBar(progress: progress, accent: accent),
              ),
              const SizedBox(width: AppSpacing.md),
              _MiniValuePill(
                label: '${(progress * 100).round()}%',
                icon: Icons.bolt_rounded,
                accent: accent,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PrayerDetailRow extends StatelessWidget {
  const _PrayerDetailRow({required this.record});

  final DayPrayerRecord record;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isJumuah = record.isJumuah;
    final status = isJumuah ? record.jumuahStatus : record.fardStatus;
    final completed = _isPrayerCompleted(record);
    final missed = _isPrayerMissed(record);

    return _ProgressDetailRow(
      title: _titleCase(record.prayerName),
      targetLabel: isJumuah ? 'Jumuah prayer' : 'Fard prayer',
      completedLabel: _statusText(status),
      progress: completed ? 1 : 0,
      status: completed
          ? _DetailStatus.completed
          : missed
          ? _DetailStatus.missed
          : record.loggedAt == null
          ? _DetailStatus.notMarked
          : _DetailStatus.partial,
      accent: tokens.prayerAccent,
    );
  }
}

class _ReflectionDetailRow extends StatelessWidget {
  const _ReflectionDetailRow({required this.record});

  final DayReflectionRecord record;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final logged = record.loggedAt != null;
    final title = logged && record.isPrivate
        ? 'Private reflection'
        : record.title;

    return _ProgressDetailRow(
      title: title,
      targetLabel: 'Reflection check-in',
      completedLabel: logged ? _statusText(record.status) : 'Not marked',
      progress: record.isPositive ? 1 : 0,
      status: record.isPositive
          ? _DetailStatus.completed
          : logged
          ? _DetailStatus.missed
          : _DetailStatus.notMarked,
      accent: tokens.reflectionAccent,
    );
  }
}

class _EmptyDetailRow extends StatelessWidget {
  const _EmptyDetailRow({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Text(
        message,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final _DetailStatus status;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final accent = switch (status) {
      _DetailStatus.completed => tokens.successColor,
      _DetailStatus.partial => tokens.warningColor,
      _DetailStatus.missed => tokens.dangerColor,
      _DetailStatus.notMarked => tokens.textMuted,
      _DetailStatus.empty => tokens.textMuted,
    };
    final label = switch (status) {
      _DetailStatus.completed => 'Completed',
      _DetailStatus.partial => 'Partial',
      _DetailStatus.missed => 'Missed',
      _DetailStatus.notMarked => 'Not marked',
      _DetailStatus.empty => 'Empty',
    };

    return PremiumMetricChip(label: label, accent: accent);
  }
}

enum _DetailStatus { completed, partial, missed, notMarked, empty }

class _SectionStat {
  const _SectionStat({
    required this.title,
    required this.icon,
    required this.accent,
    required this.completedLabel,
    required this.targetLabel,
    required this.progress,
  });

  final String title;
  final IconData icon;
  final Color accent;
  final String completedLabel;
  final String targetLabel;
  final double progress;
}

List<_SectionStat> _sectionStats(
  BuildContext context,
  List<CalendarDaySummary> days,
) {
  final tokens = context.tokens;
  final prayerCompleted = days.fold<int>(
    0,
    (sum, day) => sum + day.prayerCompletedCount,
  );
  final prayerTarget = days.fold<int>(
    0,
    (sum, day) => sum + day.prayerTargetCount,
  );
  final amalCompleted = days.fold<int>(
    0,
    (sum, day) => sum + day.amalCompletedCount,
  );
  final amalTarget = days.fold<int>(0, (sum, day) => sum + day.amalTargetCount);
  final dhikrCompleted = days.fold<int>(
    0,
    (sum, day) => sum + day.dhikrCompletedTotal,
  );
  final dhikrTarget = days.fold<int>(
    0,
    (sum, day) => sum + day.dhikrTargetTotal,
  );
  final readingCompleted = days.fold<double>(
    0,
    (sum, day) => sum + day.readingCompletedTotal,
  );
  final readingTarget = days.fold<double>(
    0,
    (sum, day) => sum + day.readingTargetTotal,
  );
  final reflectionPositive = days.fold<int>(
    0,
    (sum, day) => sum + day.reflectionPositiveCount,
  );
  final reflectionTarget = days.fold<int>(
    0,
    (sum, day) => sum + day.reflectionTotalCount,
  );
  final kazaCompleted = days.fold<int>(
    0,
    (sum, day) => sum + day.kazaCompletedCount,
  );

  return [
    _SectionStat(
      title: 'Prayer',
      icon: Icons.mosque_outlined,
      accent: tokens.prayerAccent,
      completedLabel: prayerCompleted.toString(),
      targetLabel: prayerTarget.toString(),
      progress: _ratio(prayerCompleted, prayerTarget),
    ),
    _SectionStat(
      title: 'Daily Amal',
      icon: Icons.checklist_outlined,
      accent: tokens.amalAccent,
      completedLabel: amalCompleted.toString(),
      targetLabel: amalTarget.toString(),
      progress: _ratio(amalCompleted, amalTarget),
    ),
    _SectionStat(
      title: 'Dhikr',
      icon: Icons.repeat_outlined,
      accent: tokens.dhikrAccent,
      completedLabel: dhikrCompleted.toString(),
      targetLabel: dhikrTarget.toString(),
      progress: _ratio(dhikrCompleted, dhikrTarget),
    ),
    _SectionStat(
      title: 'Reading',
      icon: Icons.auto_stories_outlined,
      accent: tokens.readingAccent,
      completedLabel: _compactNumber(readingCompleted),
      targetLabel: _compactNumber(readingTarget),
      progress: _ratio(readingCompleted, readingTarget),
    ),
    _SectionStat(
      title: 'Reflection',
      icon: Icons.shield_outlined,
      accent: tokens.reflectionAccent,
      completedLabel: reflectionPositive.toString(),
      targetLabel: reflectionTarget.toString(),
      progress: _ratio(reflectionPositive, reflectionTarget),
    ),
    _SectionStat(
      title: 'Kaza',
      icon: Icons.history_rounded,
      accent: tokens.warningColor,
      completedLabel: kazaCompleted.toString(),
      targetLabel: 'Separate',
      progress: kazaCompleted > 0 ? 1 : 0,
    ),
  ];
}

Color _dayAccent(AppThemeTokens tokens, CalendarDaySummary summary) {
  if (summary.isPerfectDay) return tokens.successColor;
  if (summary.missedCount > 0) return tokens.dangerColor;
  if (summary.partialCount > 0 || summary.hasAnyActivity) {
    return tokens.warningColor;
  }
  if (summary.hasAnyRecord) return tokens.infoColor;
  return tokens.textMuted;
}

double _calendarHeatAlpha(CalendarDaySummary summary) {
  if (!summary.hasAnyRecord) return 0.02;
  if (summary.isPerfectDay) return 0.22;
  if (summary.missedCount > 0) return 0.14;
  if (summary.partialCount > 0 || summary.hasAnyActivity) return 0.18;
  return 0.1;
}

String _encouragementFor(double progress) {
  if (progress >= 1) return 'A full day of steady care. May it continue.';
  if (progress >= 0.65) return 'A strong rhythm is forming. Keep it gentle.';
  if (progress > 0) return 'Every marked step counts. Continue with ease.';
  return 'Begin with one small amal. The day is still open.';
}

_DetailStatus _progressStatus({
  required bool isCompleted,
  required bool isPartial,
  required DateTime? loggedAt,
}) {
  if (isCompleted) return _DetailStatus.completed;
  if (isPartial) return _DetailStatus.partial;
  if (loggedAt != null) return _DetailStatus.partial;
  return _DetailStatus.notMarked;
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

String _periodTitle(StatsViewMode mode, PeriodStatsReport report) {
  return switch (mode) {
    StatsViewMode.daily => _dateLabel(report.startDate),
    StatsViewMode.weekly =>
      '${_dateLabel(report.startDate)} - ${_dateLabel(report.endDate)}',
    StatsViewMode.monthly ||
    StatsViewMode.calendar => _monthLabel(report.startDate),
  };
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
