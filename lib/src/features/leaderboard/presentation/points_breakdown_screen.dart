import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl;

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../application/leaderboard_providers.dart';
import '../data/leaderboard_repository.dart';
import '../domain/leaderboard_period.dart';
import '../domain/points_breakdown.dart';
import 'leaderboard_rules_sheet.dart';
import 'leaderboard_widgets.dart';
import 'points_breakdown_widgets.dart';

/// Opens the member's own Points Breakdown.
Future<void> openPointsBreakdown(BuildContext context) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const PointsBreakdownScreen()),
  );
}

/// The Points Breakdown page's periods.
enum PointsBreakdownPeriod { day, week, month, all }

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// How the leaderboard's points were counted, for the member alone: today
/// (or another day) part by part, a week, a month and all time. Every total
/// is the server's (`points_my_days`); the lines inside a part come from
/// this phone and show their points only where they add up to the
/// server's number.
class PointsBreakdownScreen extends ConsumerStatefulWidget {
  const PointsBreakdownScreen({super.key});

  @override
  ConsumerState<PointsBreakdownScreen> createState() =>
      _PointsBreakdownScreenState();
}

class _PointsBreakdownScreenState extends ConsumerState<PointsBreakdownScreen> {
  PointsBreakdownPeriod _period = PointsBreakdownPeriod.day;

  /// The day the period is shown around (null: today).
  DateTime? _anchor;

  void _select(PointsBreakdownPeriod period) => setState(() {
    _period = period;
    _anchor = null;
  });

  void _openDay(DateTime day) => setState(() {
    _period = PointsBreakdownPeriod.day;
    _anchor = _dateOnly(day);
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final today = _dateOnly(ref.watch(todayDateProvider));
    final status = ref.watch(leaderboardStatusProvider);
    final value = status.value;
    final gender = ref.watch(leaderboardGenderProvider);
    final board = boardsFor(value?.gender ?? gender).firstOrNull;

    final Widget body;
    if (value == null) {
      body = status.hasError
          ? PointsMessage(
              text: l10n.leaderboardError,
              action: l10n.leaderboardRetry,
              onPressed: () => ref.read(leaderboardActionsProvider).refresh(),
            )
          : const PointsLoading();
    } else if (!value.joined) {
      body = PointsMessage(text: l10n.leaderboardJoinBody);
    } else {
      final anchor = _anchor ?? today;
      body = RefreshIndicator(
        color: tokens.primaryAccent,
        onRefresh: () async {
          ref.invalidate(leaderboardDaysProvider);
          ref.read(leaderboardActionsProvider).refresh();
        },
        child: ListView(
          key: const ValueKey('points-breakdown-list'),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            120,
          ),
          children: [
            PointsPeriodSelector(selected: _period, onSelected: _select),
            const SizedBox(height: AppSpacing.sm),
            if (_period != PointsBreakdownPeriod.all)
              _PeriodNavigator(
                period: _period,
                anchor: anchor,
                today: today,
                onChanged: (day) => setState(() => _anchor = day),
              ),
            const SizedBox(height: AppSpacing.sm),
            AnimatedSwitcher(
              duration: leaderboardMotion(
                context,
                const Duration(milliseconds: 220),
              ),
              child: KeyedSubtree(
                key: ValueKey('${_period.name}-$anchor'),
                child: switch (_period) {
                  PointsBreakdownPeriod.day => PointsDayView(
                    day: anchor,
                    today: today,
                  ),
                  PointsBreakdownPeriod.week => PointsWeekView(
                    weekStart: leaderboardWeekStart(anchor),
                    today: today,
                    onOpenDay: _openDay,
                  ),
                  PointsBreakdownPeriod.month => PointsMonthView(
                    month: DateTime(anchor.year, anchor.month),
                    today: today,
                    onOpenDay: _openDay,
                  ),
                  PointsBreakdownPeriod.all => PointsAllTimeView(
                    today: today,
                    status: value,
                    onOpenDay: _openDay,
                  ),
                },
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        title: Text(l10n.pointsBreakdownTitle),
        backgroundColor: tokens.pageBackground,
        surfaceTintColor: Colors.transparent,
        actions: [
          if (board != null)
            IconButton(
              key: const ValueKey('points-breakdown-rules-info'),
              tooltip: l10n.leaderboardRulesTooltip,
              icon: Icon(Icons.info_outline_rounded, color: tokens.textPrimary),
              onPressed: () => showLeaderboardRulesSheet(context, board),
            ),
        ],
      ),
      body: body,
    );
  }
}

/// ‹ the period's name ›; never before the boards' first day, never past
/// today.
class _PeriodNavigator extends StatelessWidget {
  const _PeriodNavigator({
    required this.period,
    required this.anchor,
    required this.today,
    required this.onChanged,
  });

  final PointsBreakdownPeriod period;
  final DateTime anchor;
  final DateTime today;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final locale = l10n.localeName;
    final first = _dateOnly(leaderboardStartDate);

    final (
      DateTime start,
      DateTime previous,
      DateTime next,
      String label,
    ) = switch (period) {
      PointsBreakdownPeriod.day => (
        anchor,
        anchor.subtract(const Duration(days: 1)),
        anchor.add(const Duration(days: 1)),
        anchor == today
            ? l10n.pointsPeriodToday
            : intl.DateFormat('EEEE, d MMMM', locale).format(anchor),
      ),
      PointsBreakdownPeriod.week => () {
        final start = leaderboardWeekStart(anchor);
        final end = start.add(const Duration(days: 6));
        final sameMonth = start.month == end.month;
        final from = intl.DateFormat(
          sameMonth ? 'd' : 'd MMM',
          locale,
        ).format(start);
        final to = intl.DateFormat('d MMM', locale).format(end);
        return (
          start,
          start.subtract(const Duration(days: 7)),
          start.add(const Duration(days: 7)),
          '$from – $to',
        );
      }(),
      PointsBreakdownPeriod.month => () {
        final start = DateTime(anchor.year, anchor.month);
        return (
          start,
          DateTime(start.year, start.month - 1),
          DateTime(start.year, start.month + 1),
          intl.DateFormat('MMMM y', locale).format(start),
        );
      }(),
      PointsBreakdownPeriod.all => (anchor, anchor, anchor, ''),
    };

    final firstOfKind = switch (period) {
      PointsBreakdownPeriod.week => leaderboardWeekStart(first),
      PointsBreakdownPeriod.month => DateTime(first.year, first.month),
      _ => first,
    };
    final canGoBack = start.isAfter(firstOfKind);
    final canGoForward = !next.isAfter(today);

    return Row(
      children: [
        IconButton(
          key: const ValueKey('points-period-previous'),
          tooltip: l10n.leaderboardPrevious,
          onPressed: canGoBack ? () => onChanged(previous) : null,
          icon: const Icon(Icons.chevron_left_rounded),
          color: tokens.textPrimary,
        ),
        Expanded(
          child: Text(
            leaderboardDigits(l10n, label),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        IconButton(
          key: const ValueKey('points-period-next'),
          tooltip: l10n.leaderboardNext,
          onPressed: canGoForward
              ? () => onChanged(next.isAfter(today) ? today : next)
              : null,
          icon: const Icon(Icons.chevron_right_rounded),
          color: tokens.textPrimary,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// A day
// ---------------------------------------------------------------------------

/// One day: the total, the six parts (each opens to its lines) and the
/// week's run bonus.
class PointsDayView extends ConsumerStatefulWidget {
  const PointsDayView({required this.day, required this.today, super.key});

  final DateTime day;
  final DateTime today;

  @override
  ConsumerState<PointsDayView> createState() => _PointsDayViewState();
}

class _PointsDayViewState extends ConsumerState<PointsDayView> {
  PointsCategory? _open;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final day = widget.day;
    final weekStart = leaderboardWeekStart(day);
    final weekEnd = weekStart.add(const Duration(days: 6));
    final days = ref.watch(
      leaderboardDaysProvider((
        from: weekStart,
        to: weekEnd.isAfter(widget.today) ? widget.today : weekEnd,
      )),
    );
    final local = ref.watch(leaderboardLocalDayProvider(day)).value;
    final list = days.value;

    if (list == null) {
      return days.hasError
          ? PointsMessage(
              text: l10n.leaderboardError,
              action: l10n.leaderboardRetry,
              onPressed: () => ref.invalidate(leaderboardDaysProvider),
            )
          : const PointsLoading();
    }

    final server = list.where((d) => _dateOnly(d.day) == day).firstOrNull;
    final mismatch =
        server != null &&
        server.eligible &&
        !server.isFinal &&
        local != null &&
        PointsCategory.values.any(
          (c) => local.pointsIn(c) != pointsIn(server, c),
        );
    final bonus = pointsWeekBonuses(list).firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PointsDayHero(day: server, isToday: day == widget.today),
        if (mismatch) ...[
          const SizedBox(height: AppSpacing.md),
          PointsNote(text: l10n.pointsLocalMismatch),
        ],
        if (server != null && server.eligible) ...[
          const SizedBox(height: AppSpacing.xl),
          PointsSectionTitle(l10n.pointsByCategory),
          const SizedBox(height: AppSpacing.md),
          PointsCategoryCard(
            points: {
              for (final c in PointsCategory.values) c: pointsIn(server, c),
            },
            max: {
              for (final c in PointsCategory.values) c: pointsMaxIn(server, c),
            },
            open: _open,
            onToggle: (c) => setState(() => _open = _open == c ? null : c),
            details: (c) => PointsCategoryDetails(
              category: c,
              server: server,
              local: local,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        PointsWeekBonusCard(
          bonus:
              bonus ??
              PointsWeekBonus(weekStart: weekStart, fullRun: 0, perfectRun: 0),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// A week
// ---------------------------------------------------------------------------

class PointsWeekView extends ConsumerWidget {
  const PointsWeekView({
    required this.weekStart,
    required this.today,
    required this.onOpenDay,
    super.key,
  });

  final DateTime weekStart;
  final DateTime today;
  final ValueChanged<DateTime> onOpenDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final weekEnd = weekStart.add(const Duration(days: 6));
    final lastStart = weekStart.subtract(const Duration(days: 7));
    final to = weekEnd.isAfter(today) ? today : weekEnd;
    final both = ref.watch(leaderboardDaysProvider((from: lastStart, to: to)));
    final list = both.value;
    if (list == null) {
      return both.hasError
          ? PointsMessage(
              text: l10n.leaderboardError,
              action: l10n.leaderboardRetry,
              onPressed: () => ref.invalidate(leaderboardDaysProvider),
            )
          : const PointsLoading();
    }
    final week = list.where((d) => !d.day.isBefore(weekStart)).toList();
    final totals = PointsPeriodTotals.of(week);
    final compare = pointsWeekComparison(
      list,
      weekStart,
      weekEnd.isAfter(today) ? today : weekEnd,
    );
    final hasLastWeek = list.any(
      (d) => d.day.isBefore(weekStart) && d.eligible,
    );
    final bonus =
        totals.weeks.firstOrNull ??
        PointsWeekBonus(weekStart: weekStart, fullRun: 0, perfectRun: 0);

    String compareText() {
      if (!hasLastWeek) return l10n.pointsCompareNone;
      final diff = compare.thisWeek - compare.lastWeek;
      final days = '${compare.days}';
      return leaderboardDigits(
        l10n,
        diff > 0
            ? l10n.pointsCompareMore('$diff', days)
            : diff < 0
            ? l10n.pointsCompareLess('${-diff}', days)
            : l10n.pointsCompareSame(days),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PointsTotalsCard(totals: totals, note: compareText()),
        const SizedBox(height: AppSpacing.md),
        PointsBarChart(
          days: [for (var i = 0; i < 7; i++) weekStart.add(Duration(days: i))],
          data: totals.days,
          today: today,
          weekdayLabels: true,
          onOpenDay: onOpenDay,
        ),
        if (totals.countedDays > 0) ...[
          const SizedBox(height: AppSpacing.xl),
          PointsSectionTitle(l10n.pointsByCategory),
          const SizedBox(height: AppSpacing.md),
          PointsCategoryCard(
            points: totals.categoryPoints,
            max: totals.categoryMax,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        PointsWeekBonusCard(bonus: bonus),
        if (week.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xl),
          PointsSectionTitle(l10n.leaderboardDaysTitle),
          const SizedBox(height: AppSpacing.md),
          for (final day in week.reversed) ...[
            PointsDayTile(day: day, onOpenDay: onOpenDay),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// A month
// ---------------------------------------------------------------------------

class PointsMonthView extends ConsumerWidget {
  const PointsMonthView({
    required this.month,
    required this.today,
    required this.onOpenDay,
    super.key,
  });

  final DateTime month;
  final DateTime today;
  final ValueChanged<DateTime> onOpenDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final last = DateTime(month.year, month.month + 1, 0);
    final to = last.isAfter(today) ? today : last;
    final async = ref.watch(leaderboardDaysProvider((from: month, to: to)));
    final list = async.value;
    if (list == null) {
      return async.hasError
          ? PointsMessage(
              text: l10n.leaderboardError,
              action: l10n.leaderboardRetry,
              onPressed: () => ref.invalidate(leaderboardDaysProvider),
            )
          : const PointsLoading();
    }
    final totals = PointsPeriodTotals.of(list);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PointsTotalsCard(totals: totals, showAverage: true),
        const SizedBox(height: AppSpacing.md),
        PointsBarChart(
          // The boards' days only: nothing before their first day.
          days: [
            for (var d = 1; d <= last.day; d++)
              if (!DateTime(
                month.year,
                month.month,
                d,
              ).isBefore(_dateOnly(leaderboardStartDate)))
                DateTime(month.year, month.month, d),
          ],
          data: list,
          today: today,
          weekdayLabels: false,
          onOpenDay: onOpenDay,
        ),
        if (totals.countedDays > 0) ...[
          const SizedBox(height: AppSpacing.xl),
          PointsSectionTitle(l10n.pointsByCategory),
          const SizedBox(height: AppSpacing.md),
          PointsCategoryCard(
            points: totals.categoryPoints,
            max: totals.categoryMax,
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// All time
// ---------------------------------------------------------------------------

class PointsAllTimeView extends ConsumerWidget {
  const PointsAllTimeView({
    required this.today,
    required this.status,
    required this.onOpenDay,
    super.key,
  });

  final DateTime today;
  final LeaderboardStatus status;
  final ValueChanged<DateTime> onOpenDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final from = _dateOnly(leaderboardStartDate);
    final async = ref.watch(
      leaderboardDaysProvider((
        from: from,
        to: today.isBefore(from) ? from : today,
      )),
    );
    final list = async.value;
    if (list == null) {
      return async.hasError
          ? PointsMessage(
              text: l10n.leaderboardError,
              action: l10n.leaderboardRetry,
              onPressed: () => ref.invalidate(leaderboardDaysProvider),
            )
          : const PointsLoading();
    }
    final totals = PointsPeriodTotals.of(list);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PointsTotalsCard(
          totals: totals,
          showAverage: true,
          showBestWeek: true,
          onOpenDay: onOpenDay,
        ),
        if (totals.countedDays > 0) ...[
          const SizedBox(height: AppSpacing.xl),
          PointsSectionTitle(l10n.pointsByCategory),
          const SizedBox(height: AppSpacing.md),
          PointsCategoryCard(
            points: totals.categoryPoints,
            max: totals.categoryMax,
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        PointsSectionTitle(l10n.pointsStreakTitle),
        const SizedBox(height: AppSpacing.md),
        PointsStreakCard(
          currentStreak: status.currentStreak,
          bestStreak: math.max(status.bestStreak, status.currentStreak),
          badge: status.badge,
        ),
      ],
    );
  }
}
