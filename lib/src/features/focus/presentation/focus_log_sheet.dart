import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/app_database.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../day_planner/presentation/planner_visuals.dart';
import '../../day_planner/presentation/providers/day_planner_providers.dart';
import '../../goals/data/goals_repository.dart';
import '../../goals/presentation/providers/goals_providers.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../domain/focus_timer.dart';
import 'focus_start_sheet.dart';
import 'focus_text.dart';
import 'focus_timer_controller.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';

/// The focus of the last 7 days: every session (timer or written), today's
/// total, and "add time" for a forgotten timer. Written sessions can be
/// changed or removed while their day is in the last 7 days; timer ones can
/// be removed.
Future<void> showFocusLogSheet(BuildContext context) {
  return showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (_) => const _FocusLogSheet(),
  );
}

class _FocusLogSheet extends ConsumerWidget {
  const _FocusLogSheet();

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    FocusSession session,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: Text(l10n.focusDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(goalsRepositoryProvider).deleteSession(session.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final today = ref.watch(todayDateProvider);
    final sessions = (ref.watch(focusSessionsProvider).value ?? const [])
        .where((s) => focusDayEditable(s.day, today))
        .toList();
    final byDay = <DateTime, List<FocusSession>>{};
    for (final s in sessions) {
      (byDay[s.day] ??= []).add(s);
    }
    final goals = ref.watch(goalsByIdProvider);
    final tasks = {
      for (final t in ref.watch(planTasksProvider).value ?? const <PlanTask>[])
        t.id: t,
    };
    final custom = ref.watch(plannerCustomCategoriesProvider).value ?? const [];
    final material = MaterialLocalizations.of(context);

    String what(FocusSession s) {
      final parts = <String>[
        if (s.taskId != null) ?tasks[s.taskId]?.title,
        if (s.goalId != null) ?goals[s.goalId]?.title,
        if (s.category != null && s.taskId == null && s.goalId == null)
          plannerCategoryLook(l10n, tokens, custom, s.category!).name,
        ?s.note,
      ];
      return parts.isEmpty ? l10n.focusNoLink : parts.join(' · ');
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.focusLog,
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              PremiumPillButton(
                label: l10n.focusStartFocus,
                leadingIcon: Icons.timer_outlined,
                accentColor: tokens.primaryAccent,
                onPressed: () {
                  Navigator.of(context).pop();
                  showFocusStartSheet(context);
                },
              ),
              PremiumPillButton(
                label: l10n.focusAddManual,
                leadingIcon: Icons.edit_calendar_rounded,
                accentColor: tokens.primaryAccent,
                onPressed: () => showFocusManualSheet(context),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (byDay.isEmpty)
            PremiumInfoStrip(
              icon: Icons.timer_outlined,
              child: Text(l10n.focusLogEmpty),
            ),
          for (final entry in byDay.entries) ...[
            PremiumSectionTitle(
              label:
                  '${entry.key == today ? l10n.taskToday : DateFormat.EEEE(l10n.localeName).format(entry.key)}'
                  ' · ${material.formatShortMonthDay(entry.key)}',
              trailing: Text(
                focusDuration(
                  l10n,
                  entry.value.fold<int>(0, (sum, s) => sum + s.focusSeconds),
                ),
                style: textTheme.labelLarge?.copyWith(
                  color: tokens.primaryAccent,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final s in entry.value)
              PremiumListCard(
                leading: Icon(
                  s.source == 'manual'
                      ? Icons.edit_note_rounded
                      : Icons.timer_rounded,
                  color: tokens.primaryAccent,
                ),
                title: focusDuration(l10n, s.focusSeconds),
                subtitle:
                    '${s.source == 'manual' ? l10n.focusSourceManual : focusModeWireName(l10n, s.mode)}'
                    ' · ${what(s)}',
                trailing: IconButton(
                  tooltip: l10n.delete,
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => _delete(context, ref, s),
                ),
                onTap: s.source == 'manual'
                    ? () => showFocusManualSheet(context, initial: s)
                    : null,
              ),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ),
    );
  }
}

/// Writes down focus time by hand (a forgotten timer), for a day in the
/// last 7 days, optionally for a goal, task or category.
Future<void> showFocusManualSheet(
  BuildContext context, {
  FocusSession? initial,
}) {
  return showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (_) => _FocusManualSheet(initial: initial),
  );
}

class _FocusManualSheet extends ConsumerStatefulWidget {
  const _FocusManualSheet({this.initial});

  final FocusSession? initial;

  @override
  ConsumerState<_FocusManualSheet> createState() => _FocusManualSheetState();
}

class _FocusManualSheetState extends ConsumerState<_FocusManualSheet> {
  late DateTime _day;
  int _hours = 0;
  int _minutes = 30;
  String? _category;
  String? _goalId;
  final _note = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final today = ref.read(todayDateProvider);
    final s = widget.initial;
    _day = s?.day ?? today;
    if (s != null) {
      final total = (s.focusSeconds / 60).round();
      _hours = total ~/ 60;
      _minutes = total % 60;
      _category = s.category;
      _goalId = s.goalId;
      _note.text = s.note ?? '';
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final seconds = (_hours * 60 + _minutes) * 60;
    if (seconds <= 0) {
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(l10n.focusDurationRequired)));
      return;
    }
    if (_saving) return;
    setState(() => _saving = true);
    final s = widget.initial;
    final goal = _goalId == null ? null : ref.read(goalsByIdProvider)[_goalId];
    await ref
        .read(goalsRepositoryProvider)
        .saveSession(
          id: s?.id,
          day: _day,
          mode: focusManualMode,
          source: 'manual',
          focusSeconds: seconds,
          category: goal?.category ?? _category,
          goalId: _goalId,
          taskId: s?.taskId,
          timeKey: s?.timeKey,
          note: _note.text,
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final today = ref.watch(todayDateProvider);
    final days = [
      for (var i = 0; i < focusEditableDays; i++)
        DateTime(today.year, today.month, today.day - i),
    ];
    final goals = (ref.watch(goalsProvider).value ?? const <Goal>[])
        .where((g) => g.completedAt == null || g.id == _goalId)
        .toList();
    final custom = ref.watch(plannerCustomCategoriesProvider).value ?? const [];
    final looks = plannerCategoryLooks(l10n, tokens, custom);

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
      child: Text(
        text,
        style: textTheme.labelLarge?.copyWith(
          color: tokens.textSecondary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.initial == null
                  ? l10n.focusManualTitle
                  : l10n.focusEditManual,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.focusManualHint,
              style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
            ),
            label(l10n.focusDay),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final day in days)
                  PremiumSelectablePill(
                    label: day == today
                        ? l10n.taskToday
                        : DateFormat.E(l10n.localeName).format(day),
                    selected: day == _day,
                    dense: true,
                    filledWhenSelected: true,
                    onTap: () => setState(() => _day = day),
                  ),
              ],
            ),
            label(l10n.focusLength),
            FocusStepper(
              label: l10n.focusHours,
              value: _hours,
              min: 0,
              max: 23,
              onChanged: (v) => setState(() => _hours = v),
            ),
            FocusStepper(
              label: l10n.focusMinutesField,
              value: _minutes,
              min: 0,
              max: 55,
              step: 5,
              onChanged: (v) => setState(() => _minutes = v),
            ),
            if (goals.isNotEmpty) ...[
              label(l10n.focusGoal),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  PremiumSelectablePill(
                    label: l10n.focusNoGoal,
                    selected: _goalId == null,
                    dense: true,
                    onTap: () => setState(() => _goalId = null),
                  ),
                  for (final goal in goals)
                    PremiumSelectablePill(
                      label: goal.title,
                      selected: goal.id == _goalId,
                      dense: true,
                      filledWhenSelected: true,
                      onTap: () => setState(() => _goalId = goal.id),
                    ),
                ],
              ),
            ],
            if (_goalId == null) ...[
              label(l10n.focusCategory),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  PremiumSelectablePill(
                    label: l10n.focusNoLink,
                    selected: _category == null,
                    dense: true,
                    onTap: () => setState(() => _category = null),
                  ),
                  for (final look in looks)
                    PremiumSelectablePill(
                      label: look.name,
                      icon: look.icon,
                      selected: look.key == _category,
                      dense: true,
                      filledWhenSelected: true,
                      onTap: () => setState(() => _category = look.key),
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            PremiumTextField(
              controller: _note,
              labelText: l10n.focusNote,
              maxLines: 3,
            ),
            const SizedBox(height: AppSpacing.xl),
            PremiumPillButton(
              label: l10n.focusSave,
              leadingIcon: Icons.check_rounded,
              accentColor: tokens.primaryAccent,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
