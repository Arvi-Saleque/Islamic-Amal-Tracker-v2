import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../day_planner/presentation/planner_visuals.dart';
import '../../day_planner/presentation/providers/day_planner_providers.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../screen_time/presentation/screen_time_section.dart';
import '../../../core/feature_flags.dart';
import '../../mentor/presentation/mentor_screen.dart';
import '../../strict/presentation/daily_limits_screen.dart';
import '../../strict/presentation/focus_lock_screen.dart';
import '../../strict/presentation/salah_lock_screen.dart';
import '../../strict/presentation/sleep_lock_screen.dart';
import '../domain/time_stats.dart';
import 'focus_start_sheet.dart';
import 'focus_text.dart';
import 'time_stats_providers.dart';
import '../../../core/onboarding/presentation/showcase_tour_helpers.dart';
import '../../routines/presentation/routine_tabs_showcase.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';

/// The routine page's Time tab (phase 3b): focused time by category for a
/// day, week or month, planned vs actual, the user's daily targets, the
/// routine-and-time score, the streak and the best hour.
class TimeTab extends ConsumerWidget {
  const TimeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final view = ref.watch(timeViewProvider);
    final days = ref.watch(timeDaysProvider);
    final today = ref.watch(todayDateProvider);
    final statsAsync = ref.watch(timeStatsProvider);
    final stats = statsAsync.value;
    final custom = ref.watch(plannerCustomCategoriesProvider).value ?? const [];
    final material = MaterialLocalizations.of(context);

    PlannerCategoryLook? lookOf(String key) => key == timeNoCategory
        ? null
        : plannerCategoryLook(l10n, tokens, custom, key);
    Color colorOf(String key) => lookOf(key)?.color ?? tokens.textMuted;
    String nameOf(String key) => lookOf(key)?.name ?? l10n.focusNoLink;

    final rangeLabel = days.isEmpty
        ? ''
        : view.period == TimePeriod.day
        ? (days.first == today
              ? l10n.taskToday
              : material.formatMediumDate(days.first))
        : view.period == TimePeriod.month
        ? material.formatMonthYear(days.first)
        : '${material.formatShortMonthDay(days.first)} – '
              '${material.formatShortMonthDay(days.last)}';
    final atToday = days.isNotEmpty && !days.last.isBefore(today);
    final tour = RoutineTimeShowcase.config(
      context,
      hasScore: view.period == TimePeriod.day && days.isNotEmpty,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        showcaseStepTarget(
          config: tour,
          key: RoutineTimeShowcase.periodKey,
          child: Wrap(
            spacing: AppSpacing.sm,
            children: [
              for (final p in TimePeriod.values)
                PremiumSelectablePill(
                  label: switch (p) {
                    TimePeriod.day => l10n.timePeriodDay,
                    TimePeriod.week => l10n.timePeriodWeek,
                    TimePeriod.month => l10n.timePeriodMonth,
                  },
                  selected: view.period == p,
                  dense: true,
                  filledWhenSelected: true,
                  onTap: () => ref.read(timeViewProvider.notifier).setPeriod(p),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            IconButton(
              onPressed: () => ref.read(timeViewProvider.notifier).move(-1),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Expanded(
              child: Text(
                rangeLabel,
                textAlign: TextAlign.center,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              onPressed: atToday
                  ? null
                  : () => ref.read(timeViewProvider.notifier).move(1),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (stats == null)
          PremiumLoadingCard(accentColor: tokens.primaryAccent)
        else ...[
          showcaseStepTarget(
            config: tour,
            key: RoutineTimeShowcase.tilesKey,
            child: Row(
              children: [
                Expanded(
                  child: PremiumStatTile(
                    icon: Icons.timer_rounded,
                    title: l10n.timeFocused,
                    value: stats.totalSeconds == 0
                        ? focusDigits(l10n, 0)
                        : focusDuration(l10n, stats.totalSeconds),
                    subtitle: stats.plannedMinutes == 0
                        ? null
                        : l10n.timePlannedValue(
                            plannerDuration(l10n, stats.plannedMinutes),
                          ),
                    accent: tokens.primaryAccent,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: PremiumStatTile(
                    icon: Icons.local_fire_department_rounded,
                    title: l10n.timeStreak,
                    value: l10n.timeStreakDays(focusDigits(l10n, stats.streak)),
                    subtitle: stats.bestHour == null
                        ? null
                        : l10n.timeBestHour(
                            AppTimeFormatter.formatTimeOfDay(
                              TimeOfDay(hour: stats.bestHour!, minute: 0),
                              l10n.localeName,
                            ),
                          ),
                    accent: tokens.warningColor,
                  ),
                ),
              ],
            ),
          ),
          if (view.period == TimePeriod.day && days.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            showcaseStepTarget(
              config: tour,
              key: RoutineTimeShowcase.scoreKey,
              child: _RoutineScoreCard(day: days.first),
            ),
          ],
          if (view.period != TimePeriod.day && stats.totalSeconds > 0) ...[
            const SizedBox(height: AppSpacing.lg),
            _DayBars(stats: stats, colorOf: colorOf),
          ],
          const SizedBox(height: AppSpacing.lg),
          showcaseStepTarget(
            config: tour,
            key: RoutineTimeShowcase.categoriesKey,
            child: PremiumSectionTitle(
              label: l10n.timeByCategory,
              trailing: TextButton.icon(
                onPressed: () => showFocusTargetsSheet(context),
                icon: const Icon(Icons.flag_outlined, size: 18),
                label: Text(l10n.timeTargets),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (stats.categories.isEmpty)
            PremiumEmptyState(
              icon: Icons.timer_outlined,
              title: l10n.timeEmptyTitle,
              body: l10n.timeEmptyBody,
              accentColor: tokens.primaryAccent,
              action: PremiumPillButton(
                label: l10n.focusStartFocus,
                leadingIcon: Icons.timer_outlined,
                accentColor: tokens.primaryAccent,
                onPressed: () => showFocusStartSheet(context),
              ),
            ),
          for (final c in stats.categories) ...[
            _CategoryLine(
              time: c,
              name: nameOf(c.category),
              icon: lookOf(c.category)?.icon ?? Icons.more_horiz_rounded,
              color: colorOf(c.category),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (view.period == TimePeriod.month)
            Text(
              l10n.timeMonthNoPlan,
              style: textTheme.bodySmall?.copyWith(color: tokens.textMuted),
            ),
          // Phase 4: phone time of the shown day (stays on this phone).
          if (view.period == TimePeriod.day && days.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            PremiumSectionTitle(label: l10n.screenTimeTitle),
            const SizedBox(height: AppSpacing.sm),
            ScreenTimeSection(day: days.first),
            // Phase 5a: salah lock (Android only).
            if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) ...[
              const SizedBox(height: AppSpacing.sm),
              const SalahLockTimeCard(),
              // Phase 5b: focus lock.
              const SizedBox(height: AppSpacing.sm),
              const FocusLockTimeCard(),
              // Phase 5c: sleep lock.
              const SizedBox(height: AppSpacing.sm),
              const SleepLockTimeCard(),
              // Phase 5c-2: daily limits.
              const SizedBox(height: AppSpacing.sm),
              const DailyLimitsTimeCard(),
              // Phase 6a: sharing with a mentor (always shown while sharing;
              // held back, see FeatureFlags.mentor).
              if (FeatureFlags.mentor) ...[
                const SizedBox(height: AppSpacing.sm),
                const MentorTimeCard(),
              ],
            ],
          ],
        ],
      ],
    );
  }
}

class _RoutineScoreCard extends ConsumerWidget {
  const _RoutineScoreCard({required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final value = ref.watch(routineTimeScoreProvider(day)).value;
    final score = value?.score;
    return PremiumStatTile(
      icon: Icons.view_timeline_rounded,
      title: l10n.timeRoutineScore,
      value: score == null
          ? '–'
          : '${focusDigits(l10n, (score * 100).round())}%',
      subtitle: score == null
          ? l10n.timeRoutineScoreNone
          : l10n.timeRoutineScoreHint,
      accent: tokens.secondaryAccent,
    );
  }
}

class _CategoryLine extends StatelessWidget {
  const _CategoryLine({
    required this.time,
    required this.name,
    required this.icon,
    required this.color,
  });

  final CategoryTime time;
  final String name;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final goal = time.goalMinutes;
    final ratio = time.ratio;
    final details = <String>[
      if (time.plannedMinutes > 0)
        l10n.timePlannedValue(plannerDuration(l10n, time.plannedMinutes)),
      if (time.targetMinutes case final int target)
        l10n.timeTargetValue(plannerDuration(l10n, target)),
    ];
    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  name,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                goal == null
                    ? focusDuration(l10n, time.actualSeconds)
                    : '${time.actualSeconds == 0 ? focusDigits(l10n, 0) : focusDuration(l10n, time.actualSeconds)}'
                          ' / ${plannerDuration(l10n, goal)}',
                style: textTheme.labelLarge?.copyWith(color: color),
              ),
            ],
          ),
          if (ratio != null) ...[
            const SizedBox(height: AppSpacing.sm),
            PremiumProgressBar(
              progress: ratio.clamp(0.0, 1.0),
              color: color,
              height: 6,
            ),
          ],
          if (details.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              details.join(' · '),
              style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}

/// One stacked bar per day (week or month), coloured by category.
class _DayBars extends StatelessWidget {
  const _DayBars({required this.stats, required this.colorOf});

  final TimeStats stats;
  final Color Function(String key) colorOf;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    const height = 120.0;
    final maxSeconds = stats.days.fold<int>(
      1,
      (m, d) => d.totalSeconds > m ? d.totalSeconds : m,
    );
    final showLabels = stats.days.length <= 7;
    return SizedBox(
      height: height + (showLabels ? 20 : 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final day in stats.days)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Tooltip(
                      message: day.totalSeconds == 0
                          ? ''
                          : focusDuration(l10n, day.totalSeconds),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Column(
                          children: [
                            if (day.totalSeconds == 0)
                              Container(height: 2, color: tokens.progressTrack),
                            for (final entry in day.secondsByCategory.entries)
                              Container(
                                height: height * entry.value / maxSeconds,
                                color: colorOf(entry.key),
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (showLabels)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          MaterialLocalizations.of(
                            context,
                          ).narrowWeekdays[day.day.weekday % 7],
                          style: textTheme.labelSmall?.copyWith(
                            color: tokens.textMuted,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Sets a daily time target per category (0 = none).
Future<void> showFocusTargetsSheet(BuildContext context) {
  return showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (_) => const _FocusTargetsSheet(),
  );
}

class _FocusTargetsSheet extends ConsumerStatefulWidget {
  const _FocusTargetsSheet();

  @override
  ConsumerState<_FocusTargetsSheet> createState() => _FocusTargetsSheetState();
}

class _FocusTargetsSheetState extends ConsumerState<_FocusTargetsSheet> {
  Map<String, int>? _targets;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final saved = ref.watch(focusTargetsProvider).value;
    final targets = _targets ??= saved == null ? null : {...saved};
    final custom = ref.watch(plannerCustomCategoriesProvider).value ?? const [];
    final looks = plannerCategoryLooks(l10n, tokens, custom);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.timeTargets,
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.timeTargetsHint,
            style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          if (targets == null)
            PremiumLoadingCard(accentColor: tokens.primaryAccent)
          else
            for (final look in looks)
              Row(
                children: [
                  Icon(look.icon, color: look.color, size: 20),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: FocusStepper(
                      label:
                          '${look.name}: ${(targets[look.key] ?? 0) == 0 ? l10n.timeNoTarget : plannerDuration(l10n, targets[look.key]!)}',
                      value: targets[look.key] ?? 0,
                      min: 0,
                      max: 720,
                      step: 15,
                      onChanged: (v) => setState(() => targets[look.key] = v),
                    ),
                  ),
                ],
              ),
          const SizedBox(height: AppSpacing.xl),
          PremiumPillButton(
            label: l10n.focusSave,
            leadingIcon: Icons.check_rounded,
            accentColor: tokens.primaryAccent,
            onPressed: () async {
              final navigator = Navigator.of(context);
              await saveFocusTargets(ref, targets ?? const {});
              navigator.pop();
            },
          ),
        ],
      ),
    );
  }
}
