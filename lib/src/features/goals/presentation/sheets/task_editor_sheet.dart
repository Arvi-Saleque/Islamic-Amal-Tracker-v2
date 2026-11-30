import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/routine_time_key.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../day_planner/presentation/planner_visuals.dart';
import '../../../day_planner/presentation/providers/day_planner_providers.dart';
import '../../../home/presentation/providers/home_date_provider.dart';
import '../../../routine_times/routine_times_providers.dart';
import '../../data/goals_repository.dart';
import '../../domain/goal_rules.dart';
import '../providers/goals_providers.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';

/// Opens the task editor. [initial] null adds a task, filled with [goalId],
/// [milestoneId], [day] and [timeKey] when given (each can be changed or
/// cleared). A new task without [day] starts on today, unless
/// [noDayByDefault] (adding from a goal).
Future<void> showTaskEditorSheet(
  BuildContext context, {
  PlanTask? initial,
  String? goalId,
  String? milestoneId,
  DateTime? day,
  RoutineTimeKey? timeKey,
  bool noDayByDefault = false,
}) {
  return showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (_) => TaskEditorSheet(
      initial: initial,
      goalId: goalId,
      milestoneId: milestoneId,
      day: day,
      timeKey: timeKey,
      noDayByDefault: noDayByDefault,
    ),
  );
}

enum _DayChoice { none, today, tomorrow, picked }

/// Suggested lengths in minutes (any of them, or none).
const _estimateChoices = [15, 30, 45, 60, 90, 120];

class TaskEditorSheet extends ConsumerStatefulWidget {
  const TaskEditorSheet({
    super.key,
    this.initial,
    this.goalId,
    this.milestoneId,
    this.day,
    this.timeKey,
    this.noDayByDefault = false,
  });

  final PlanTask? initial;
  final String? goalId;
  final String? milestoneId;
  final DateTime? day;
  final RoutineTimeKey? timeKey;
  final bool noDayByDefault;

  @override
  ConsumerState<TaskEditorSheet> createState() => _TaskEditorSheetState();
}

class _TaskEditorSheetState extends ConsumerState<TaskEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title = TextEditingController(
    text: widget.initial?.title ?? '',
  );
  late final TextEditingController _note = TextEditingController(
    text: widget.initial?.note ?? '',
  );
  late String? _goalId = widget.initial?.goalId ?? widget.goalId;
  late String? _milestoneId = widget.initial?.milestoneId ?? widget.milestoneId;
  late DateTime? _day = widget.initial != null
      ? widget.initial!.day
      : widget.day ??
            (widget.noDayByDefault ? null : ref.read(todayDateProvider));
  late String? _timeKey = widget.initial?.timeKey ?? widget.timeKey?.value;
  late int? _estimate = widget.initial?.estimateMinutes;
  late String? _category = widget.initial?.category;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  _DayChoice _dayChoice(DateTime today) {
    final day = _day;
    if (day == null) return _DayChoice.none;
    final left = goalDaysLeft(day, today)!;
    if (left == 0) return _DayChoice.today;
    if (left == 1) return _DayChoice.tomorrow;
    return _DayChoice.picked;
  }

  Future<void> _pickDay(DateTime today) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day ?? today,
      firstDate: DateTime(today.year - 1),
      lastDate: DateTime(today.year + 3),
    );
    if (picked != null) setState(() => _day = picked);
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    // A time that no longer exists is dropped (kept while times still load).
    final loaded = ref.read(routineTimesProvider).value;
    final timeKey = loaded == null || loaded.any((t) => t.key.value == _timeKey)
        ? _timeKey
        : null;
    await ref
        .read(goalsRepositoryProvider)
        .saveTask(
          id: widget.initial?.id,
          title: _title.text,
          note: _note.text,
          goalId: _goalId,
          milestoneId: _milestoneId,
          day: _day,
          timeKey: timeKey,
          estimateMinutes: _estimate,
          category: _goalId == null ? _category : null,
        );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showPremiumConfirmDialog(
      context: context,
      title: l10n.taskDeleteTitle,
      content: widget.initial!.title,
      cancelText: l10n.cancel,
      confirmText: l10n.delete,
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);
    await ref.read(goalsRepositoryProvider).deleteTask(widget.initial!.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = tokens.primaryAccent;
    final today = ref.watch(todayDateProvider);
    final goals = (ref.watch(goalsProvider).value ?? const <Goal>[])
        .where((g) => g.completedAt == null || g.id == _goalId)
        .toList();
    final milestones = _goalId == null
        ? const <GoalMilestone>[]
        : ref.watch(milestonesByGoalProvider)[_goalId] ?? const [];
    final times = routineTimeOptions(
      l10n,
      ref.watch(routineTimesForPickersProvider),
    );
    final custom = ref.watch(plannerCustomCategoriesProvider).value ?? const [];
    final looks = plannerCategoryLooks(l10n, tokens, custom);
    final dayChoice = _dayChoice(today);

    Widget sectionLabel(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
      child: Text(
        text,
        style: textTheme.labelLarge?.copyWith(
          color: tokens.textSecondary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    Widget pills(List<Widget> children) => Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: children,
    );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.initial == null ? l10n.goalsNewTask : l10n.taskEdit,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              PremiumTextField(
                controller: _title,
                labelText: l10n.taskTitleLabel,
                hintText: l10n.taskTitleHint,
                autofocus: widget.initial == null,
                textInputAction: TextInputAction.next,
                validator: (value) => (value ?? '').trim().isEmpty
                    ? l10n.taskTitleRequired
                    : null,
              ),
              sectionLabel(l10n.taskDay),
              pills([
                for (final (choice, label) in [
                  (_DayChoice.today, l10n.taskToday),
                  (_DayChoice.tomorrow, l10n.taskTomorrow),
                  (_DayChoice.none, l10n.goalsNoDate),
                ])
                  PremiumSelectablePill(
                    label: label,
                    accent: accent,
                    selected: dayChoice == choice,
                    onTap: () => setState(
                      () => _day = switch (choice) {
                        _DayChoice.today => today,
                        _DayChoice.tomorrow => DateTime(
                          today.year,
                          today.month,
                          today.day + 1,
                        ),
                        _ => null,
                      },
                    ),
                  ),
                PremiumSelectablePill(
                  label: dayChoice == _DayChoice.picked
                      ? MaterialLocalizations.of(
                          context,
                        ).formatMediumDate(_day!)
                      : l10n.goalsPickDate,
                  icon: Icons.event_rounded,
                  accent: accent,
                  selected: dayChoice == _DayChoice.picked,
                  onTap: () => _pickDay(today),
                ),
              ]),
              sectionLabel(l10n.taskTime),
              pills([
                PremiumSelectablePill(
                  label: l10n.taskAnyTime,
                  accent: accent,
                  // A time that no longer exists counts as "any time".
                  selected: !times.any((o) => o.key.value == _timeKey),
                  onTap: () => setState(() => _timeKey = null),
                ),
                for (final option in times)
                  PremiumSelectablePill(
                    label: option.label,
                    icon: option.icon,
                    accent: accent,
                    selected: _timeKey == option.key.value,
                    onTap: () => setState(() => _timeKey = option.key.value),
                  ),
              ]),
              sectionLabel(l10n.taskGoal),
              pills([
                PremiumSelectablePill(
                  label: l10n.taskNoGoal,
                  accent: accent,
                  selected: _goalId == null,
                  onTap: () => setState(() {
                    _goalId = null;
                    _milestoneId = null;
                  }),
                ),
                for (final goal in goals)
                  PremiumSelectablePill(
                    label: goal.title,
                    icon: Icons.flag_rounded,
                    accent: accent,
                    selected: _goalId == goal.id,
                    onTap: () => setState(() {
                      if (_goalId != goal.id) _milestoneId = null;
                      _goalId = goal.id;
                    }),
                  ),
              ]),
              if (milestones.isNotEmpty) ...[
                sectionLabel(l10n.taskMilestone),
                pills([
                  PremiumSelectablePill(
                    label: l10n.taskNoMilestone,
                    accent: accent,
                    selected: _milestoneId == null,
                    onTap: () => setState(() => _milestoneId = null),
                  ),
                  for (final milestone in milestones)
                    PremiumSelectablePill(
                      label: milestone.title,
                      accent: accent,
                      selected: _milestoneId == milestone.id,
                      onTap: () => setState(() => _milestoneId = milestone.id),
                    ),
                ]),
              ],
              if (_goalId == null) ...[
                sectionLabel(l10n.plannerCategory),
                pills([
                  PremiumSelectablePill(
                    label: l10n.goalsNoCategory,
                    accent: accent,
                    selected: _category == null,
                    onTap: () => setState(() => _category = null),
                  ),
                  for (final look in looks)
                    PremiumSelectablePill(
                      label: look.name,
                      icon: look.icon,
                      selected: _category == look.key,
                      filledWhenSelected: true,
                      onTap: () => setState(() => _category = look.key),
                    ),
                ]),
              ],
              sectionLabel(l10n.taskEstimate),
              pills([
                PremiumSelectablePill(
                  label: l10n.taskNoEstimate,
                  accent: accent,
                  selected: _estimate == null,
                  onTap: () => setState(() => _estimate = null),
                ),
                for (final minutes in {
                  ..._estimateChoices,
                  ?_estimate,
                }.toList()..sort())
                  PremiumSelectablePill(
                    label: plannerDuration(l10n, minutes),
                    accent: accent,
                    selected: _estimate == minutes,
                    onTap: () => setState(() => _estimate = minutes),
                  ),
              ]),
              const SizedBox(height: AppSpacing.lg),
              PremiumTextField(
                controller: _note,
                labelText: l10n.plannerNote,
                minLines: 1,
                maxLines: 3,
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving ? null : Navigator.of(context).pop,
                      child: Text(l10n.cancel),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FilledButton(
                      onPressed: _saving ? null : _save,
                      child: Text(l10n.save),
                    ),
                  ),
                ],
              ),
              if (widget.initial != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Center(
                  child: TextButton.icon(
                    onPressed: _saving ? null : _delete,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: tokens.dangerColor,
                    ),
                    label: Text(
                      l10n.delete,
                      style: TextStyle(color: tokens.dangerColor),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
