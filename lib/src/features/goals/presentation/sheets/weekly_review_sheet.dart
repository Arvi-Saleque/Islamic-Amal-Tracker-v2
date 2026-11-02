import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../home/presentation/providers/home_date_provider.dart';
import '../../data/goals_repository.dart';
import '../../data/sync/goals_sync.dart';
import '../../domain/weekly_review_rules.dart';
import '../goal_text.dart';
import '../providers/goals_providers.dart';
import '../providers/weekly_review_providers.dart';

/// At most this many focus goals.
const weeklyReviewMaxFocus = 3;

/// "1 Nov – 7 Nov" for a week.
String weeklyReviewRangeLabel(BuildContext context, ReviewWeek week) {
  final l10n = AppLocalizations.of(context);
  final material = MaterialLocalizations.of(context);
  return l10n.weeklyReviewWeekRange(
    material.formatShortMonthDay(week.start),
    material.formatShortMonthDay(week.end),
  );
}

/// Opens the review of [week]: four steps (how it went, what is left,
/// next week's focus, notes). Every step can be skipped and the review can
/// be finished from any step.
Future<void> showWeeklyReviewSheet(BuildContext context, ReviewWeek week) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (_) => _WeeklyReviewSheet(week: week),
  );
}

class _Leftover {
  const _Leftover(this.choice, [this.day]);

  final LeftoverChoice choice;
  final DateTime? day;
}

class _WeeklyReviewSheet extends ConsumerStatefulWidget {
  const _WeeklyReviewSheet({required this.week});

  final ReviewWeek week;

  @override
  ConsumerState<_WeeklyReviewSheet> createState() => _WeeklyReviewSheetState();
}

class _WeeklyReviewSheetState extends ConsumerState<_WeeklyReviewSheet> {
  static const _steps = 4;

  int _step = 0;
  bool _saving = false;
  bool _prefilled = false;
  final _choices = <String, _Leftover>{};
  final _focus = <String>{};
  final _wentWell = TextEditingController();
  final _toChange = TextEditingController();

  @override
  void dispose() {
    _wentWell.dispose();
    _toChange.dispose();
    super.dispose();
  }

  /// The days a leftover task can go to: the week after the reviewed one,
  /// or the coming 7 days when that week is already over.
  List<DateTime> _targetDays(DateTime today) {
    final next = widget.week.next;
    if (!next.end.isBefore(today)) {
      return next.days.where((d) => !d.isBefore(today)).toList();
    }
    return [
      for (var i = 0; i < 7; i++)
        DateTime(today.year, today.month, today.day + i),
    ];
  }

  void _prefill(WeeklyReview? review, List<Goal> goals) {
    if (_prefilled) return;
    _prefilled = true;
    if (review == null) return;
    final byRemote = {for (final goal in goals) goal.remoteId: goal.id};
    for (final remoteId in GoalsSyncMapper.focusIds(review.focusGoalIds)) {
      final id = byRemote[remoteId];
      if (id != null) _focus.add(id);
    }
    _wentWell.text = review.wentWell ?? '';
    _toChange.text = review.toChange ?? '';
  }

  Future<void> _finish() async {
    if (_saving) return;
    setState(() => _saving = true);
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final repo = ref.read(goalsRepositoryProvider);
    final goals = ref.read(goalsByIdProvider);
    try {
      await repo.rearrangeTasks(
        moves: {
          for (final entry in _choices.entries)
            if (entry.value.choice == LeftoverChoice.moveToDay)
              entry.key: entry.value.day
            else if (entry.value.choice == LeftoverChoice.noDate)
              entry.key: null,
        },
        drop: [
          for (final entry in _choices.entries)
            if (entry.value.choice == LeftoverChoice.drop) entry.key,
        ],
      );
      await repo.saveReview(
        weekStart: widget.week.start,
        focusGoalIds: [
          for (final id in _focus)
            if (goals[id] case final goal?) goal.remoteId,
        ],
        wentWell: _wentWell.text,
        toChange: _toChange.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger?.showSnackBar(SnackBar(content: Text(l10n.weeklyReviewSaved)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final today = ref.watch(todayDateProvider);
    final goals = ref.watch(goalsProvider).value ?? const <Goal>[];
    final review = ref.watch(reviewsByWeekProvider)[widget.week.start];
    _prefill(review, goals);
    final summaryAsync = ref.watch(weeklySummaryProvider(widget.week));
    final summary = summaryAsync.value;

    final titles = [
      l10n.weeklyReviewStepSummary,
      l10n.weeklyReviewStepLeftover,
      l10n.weeklyReviewStepFocus,
      l10n.weeklyReviewStepNotes,
    ];

    final Widget body = summary == null
        ? PremiumLoadingCard(accentColor: tokens.primaryAccent)
        : switch (_step) {
            0 => _SummaryStep(summary: summary),
            1 => _LeftoverStep(
              tasks: summary.leftover,
              targetDays: _targetDays(today),
              choices: _choices,
              onChanged: () => setState(() {}),
            ),
            2 => _FocusStep(
              goals: goals.where((g) => g.completedAt == null).toList(),
              selected: _focus,
              onChanged: () => setState(() {}),
            ),
            _ => _NotesStep(wentWell: _wentWell, toChange: _toChange),
          };

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.weeklyReviewButton,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              weeklyReviewRangeLabel(context, widget.week),
              style: textTheme.bodySmall?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (var i = 0; i < _steps; i++)
                  PremiumSelectablePill(
                    label: titles[i],
                    selected: i == _step,
                    dense: true,
                    filledWhenSelected: true,
                    onTap: () => setState(() => _step = i),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.weeklyReviewStepOf(
                goalDigits(l10n, _step + 1),
                goalDigits(l10n, _steps),
              ),
              style: textTheme.labelSmall?.copyWith(color: tokens.textMuted),
            ),
            const SizedBox(height: AppSpacing.lg),
            body,
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                if (_step > 0)
                  TextButton(
                    onPressed: () => setState(() => _step--),
                    child: Text(l10n.weeklyReviewBack),
                  ),
                const Spacer(),
                if (_step < _steps - 1) ...[
                  TextButton(
                    onPressed: _saving ? null : _finish,
                    child: Text(l10n.weeklyReviewFinish),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  PremiumPillButton(
                    label: l10n.weeklyReviewNext,
                    trailingIcon: Icons.arrow_forward_rounded,
                    accentColor: tokens.primaryAccent,
                    onPressed: () => setState(() => _step++),
                  ),
                ] else
                  PremiumPillButton(
                    label: l10n.weeklyReviewFinish,
                    leadingIcon: Icons.check_rounded,
                    accentColor: tokens.primaryAccent,
                    onPressed: _saving ? () {} : _finish,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryStep extends StatelessWidget {
  const _SummaryStep({required this.summary});

  final WeeklySummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    String n(int value) => goalDigits(l10n, value);

    if (summary.isEmpty) {
      return PremiumInfoStrip(
        icon: Icons.wb_sunny_outlined,
        child: Text(l10n.weeklyReviewEmptyWeek),
      );
    }

    final blocks =
        summary.blocksDone + summary.blocksPartial + summary.blocksSkipped;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: PremiumStatTile(
                icon: Icons.task_alt_rounded,
                title: l10n.weeklyReviewTasksDone,
                value: n(summary.tasksDone),
                subtitle: summary.tasksPlanned == 0
                    ? null
                    : l10n.weeklyReviewTasksPlanned(n(summary.tasksPlanned)),
                accent: tokens.successColor,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: PremiumStatTile(
                icon: Icons.pending_actions_rounded,
                title: l10n.weeklyReviewLeftoverCount,
                value: n(summary.leftover.length),
                accent: tokens.warningColor,
              ),
            ),
          ],
        ),
        if (summary.goalsReached > 0 || blocks > 0) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              if (summary.goalsReached > 0)
                Expanded(
                  child: PremiumStatTile(
                    icon: Icons.emoji_events_rounded,
                    title: l10n.weeklyReviewGoalsReached,
                    value: n(summary.goalsReached),
                    accent: tokens.primaryAccent,
                  ),
                ),
              if (summary.goalsReached > 0 && blocks > 0)
                const SizedBox(width: AppSpacing.sm),
              if (blocks > 0)
                Expanded(
                  child: PremiumStatTile(
                    icon: Icons.view_timeline_rounded,
                    title: l10n.weeklyReviewBlocks,
                    value: n(summary.blocksDone),
                    subtitle: l10n.weeklyReviewBlocksValue(
                      n(summary.blocksDone),
                      n(summary.blocksPartial),
                      n(summary.blocksSkipped),
                    ),
                    accent: tokens.secondaryAccent,
                  ),
                ),
            ],
          ),
        ],
        if (summary.goals.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          PremiumSectionTitle(label: l10n.weeklyReviewGoalsTitle),
          const SizedBox(height: AppSpacing.sm),
          for (final line in summary.goals) ...[
            PremiumCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    line.goal.title,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (line.progress.ratio != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    PremiumProgressBar(
                      progress: line.progress.ratio!,
                      height: 6,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      if (line.reachedThisWeek)
                        _Tag(
                          label: l10n.weeklyReviewGoalReached,
                          color: tokens.successColor,
                        ),
                      if (line.doneThisWeek > 0)
                        _Tag(
                          label: l10n.weeklyReviewGoalDoneThisWeek(
                            n(line.doneThisWeek),
                          ),
                          color: tokens.primaryAccent,
                        ),
                      if (line.isOverdue)
                        _Tag(
                          label: l10n.weeklyReviewGoalLate,
                          color: tokens.dangerColor,
                        )
                      else if (line.isDueSoon)
                        _Tag(
                          label: l10n.weeklyReviewGoalDueSoon,
                          color: tokens.warningColor,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs / 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppSpacing.md),
      ),
      child: Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.labelSmall?.copyWith(color: color),
      ),
    );
  }
}

class _LeftoverStep extends ConsumerWidget {
  const _LeftoverStep({
    required this.tasks,
    required this.targetDays,
    required this.choices,
    required this.onChanged,
  });

  final List<PlanTask> tasks;
  final List<DateTime> targetDays;
  final Map<String, _Leftover> choices;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final today = ref.watch(todayDateProvider);
    final goals = ref.watch(goalsByIdProvider);
    String dayName(DateTime day) =>
        DateFormat.E(l10n.localeName).format(day);

    if (tasks.isEmpty) {
      return PremiumInfoStrip(
        icon: Icons.celebration_outlined,
        accent: tokens.successColor,
        child: Text(l10n.weeklyReviewLeftoverEmpty),
      );
    }
    final firstDay = targetDays.isEmpty ? today : targetDays.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.weeklyReviewLeftoverHint,
          style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            PremiumSelectablePill(
              label: l10n.weeklyReviewAllTo(dayName(firstDay)),
              icon: Icons.east_rounded,
              selected: false,
              dense: true,
              onTap: () {
                for (final task in tasks) {
                  choices[task.id] = _Leftover(
                    LeftoverChoice.moveToDay,
                    firstDay,
                  );
                }
                onChanged();
              },
            ),
            PremiumSelectablePill(
              label: l10n.weeklyReviewAllKeep,
              icon: Icons.undo_rounded,
              selected: false,
              dense: true,
              onTap: () {
                choices.clear();
                onChanged();
              },
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        for (final task in tasks) ...[
          PremiumCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  task.title,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  [
                    if (task.day != null) goalDayLabel(context, task.day!, today),
                    if (task.goalId != null) ?goals[task.goalId]?.title,
                  ].join(' · '),
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _LeftoverChoices(
                  current: choices[task.id] ?? const _Leftover(
                    LeftoverChoice.keep,
                  ),
                  targetDays: targetDays,
                  dayName: dayName,
                  onPick: (value) {
                    if (value.choice == LeftoverChoice.keep) {
                      choices.remove(task.id);
                    } else {
                      choices[task.id] = value;
                    }
                    onChanged();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _LeftoverChoices extends StatelessWidget {
  const _LeftoverChoices({
    required this.current,
    required this.targetDays,
    required this.dayName,
    required this.onPick,
  });

  final _Leftover current;
  final List<DateTime> targetDays;
  final String Function(DateTime day) dayName;
  final ValueChanged<_Leftover> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final moved = current.choice == LeftoverChoice.moveToDay;
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        PremiumSelectablePill(
          label: l10n.weeklyReviewKeep,
          selected: current.choice == LeftoverChoice.keep,
          dense: true,
          onTap: () => onPick(const _Leftover(LeftoverChoice.keep)),
        ),
        PopupMenuButton<DateTime>(
          tooltip: l10n.weeklyReviewMoveTo,
          onSelected: (day) =>
              onPick(_Leftover(LeftoverChoice.moveToDay, day)),
          itemBuilder: (context) => [
            for (final day in targetDays)
              PopupMenuItem(
                value: day,
                child: Text(
                  '${dayName(day)}, '
                  '${MaterialLocalizations.of(context).formatShortMonthDay(day)}',
                ),
              ),
          ],
          child: IgnorePointer(
            child: PremiumSelectablePill(
              label: moved && current.day != null
                  ? '${l10n.weeklyReviewMoveTo}: ${dayName(current.day!)}'
                  : l10n.weeklyReviewMoveTo,
              icon: Icons.event_rounded,
              selected: moved,
              dense: true,
              onTap: () {},
            ),
          ),
        ),
        PremiumSelectablePill(
          label: l10n.weeklyReviewNoDate,
          selected: current.choice == LeftoverChoice.noDate,
          dense: true,
          onTap: () => onPick(const _Leftover(LeftoverChoice.noDate)),
        ),
        PremiumSelectablePill(
          label: l10n.weeklyReviewDrop,
          selected: current.choice == LeftoverChoice.drop,
          accent: tokens.dangerColor,
          dense: true,
          onTap: () => onPick(const _Leftover(LeftoverChoice.drop)),
        ),
      ],
    );
  }
}

class _FocusStep extends StatelessWidget {
  const _FocusStep({
    required this.goals,
    required this.selected,
    required this.onChanged,
  });

  final List<Goal> goals;
  final Set<String> selected;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    // Reached or removed goals drop out of an earlier choice.
    selected.removeWhere((id) => !goals.any((g) => g.id == id));

    if (goals.isEmpty) {
      return PremiumInfoStrip(
        icon: Icons.flag_outlined,
        child: Text(l10n.weeklyReviewFocusEmpty),
      );
    }
    final full = selected.length >= weeklyReviewMaxFocus;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.weeklyReviewFocusHint(goalDigits(l10n, weeklyReviewMaxFocus)),
          style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.weeklyReviewFocusCount(
            goalDigits(l10n, selected.length),
            goalDigits(l10n, weeklyReviewMaxFocus),
          ),
          style: textTheme.labelMedium?.copyWith(color: tokens.primaryAccent),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final goal in goals)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: selected.contains(goal.id),
            title: Text(goal.title),
            onChanged: !selected.contains(goal.id) && full
                ? null
                : (value) {
                    if (value == true) {
                      selected.add(goal.id);
                    } else {
                      selected.remove(goal.id);
                    }
                    onChanged();
                  },
          ),
      ],
    );
  }
}

class _NotesStep extends StatelessWidget {
  const _NotesStep({required this.wentWell, required this.toChange});

  final TextEditingController wentWell;
  final TextEditingController toChange;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.weeklyReviewNotesHint,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        PremiumTextField(
          controller: wentWell,
          labelText: l10n.weeklyReviewWentWell,
          minLines: 2,
          maxLines: 5,
          textInputAction: TextInputAction.newline,
          keyboardType: TextInputType.multiline,
        ),
        const SizedBox(height: AppSpacing.md),
        PremiumTextField(
          controller: toChange,
          labelText: l10n.weeklyReviewToChange,
          minLines: 2,
          maxLines: 5,
          textInputAction: TextInputAction.newline,
          keyboardType: TextInputType.multiline,
        ),
      ],
    );
  }
}
