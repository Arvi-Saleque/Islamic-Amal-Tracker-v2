import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../day_planner/presentation/planner_visuals.dart';
import '../../../day_planner/presentation/providers/day_planner_providers.dart';
import '../../../day_planner/presentation/sheets/category_editor_dialog.dart';
import '../../../home/presentation/providers/home_date_provider.dart';
import '../../data/goals_repository.dart';
import '../../domain/goal_templates.dart';
import '../goal_text.dart';
import '../providers/goals_providers.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';

/// Opens the goal editor: [initial] null adds a goal, filled from
/// [template] when given. Every field but the title can be left empty or
/// cleared; a template's suggestions are only a starting point.
/// Returns the saved goal id, or null when cancelled.
Future<String?> showGoalEditorSheet(
  BuildContext context, {
  Goal? initial,
  GoalTemplate? template,
}) {
  return showAppBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (_) => GoalEditorSheet(initial: initial, template: template),
  );
}

class _StepField {
  _StepField({this.id, String text = ''})
    : controller = TextEditingController(text: text);

  final String? id;
  final TextEditingController controller;
}

class GoalEditorSheet extends ConsumerStatefulWidget {
  const GoalEditorSheet({super.key, this.initial, this.template});

  final Goal? initial;
  final GoalTemplate? template;

  @override
  ConsumerState<GoalEditorSheet> createState() => _GoalEditorSheetState();
}

class _GoalEditorSheetState extends ConsumerState<GoalEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _note;
  String? _category;
  DateTime? _targetDate;
  final _steps = <_StepField>[];
  bool _loadedSteps = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    final template = widget.template;
    final today = ref.read(todayDateProvider);
    if (initial != null) {
      _title = TextEditingController(text: initial.title);
      _note = TextEditingController(text: initial.note ?? '');
      _category = initial.category;
      _targetDate = initial.targetDate;
    } else {
      _title = TextEditingController();
      _note = TextEditingController();
      if (template != null) {
        _category = template.category.key;
        _targetDate = DateTime(
          today.year,
          today.month,
          today.day + template.days,
        );
      }
    }
    // A template's texts are filled once the sheet knows the app language
    // (didChangeDependencies); a goal's steps come from the database.
    if (initial == null && template == null) _loadedSteps = true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loadedSteps) return;
    _loadedSteps = true;
    final template = widget.template;
    final initial = widget.initial;
    if (template != null && initial == null) {
      final locale = AppLocalizations.of(context).localeName;
      _title.text = template.title(locale);
      for (final title in template.milestoneTitles(locale)) {
        _steps.add(_StepField(text: title));
      }
    } else if (initial != null) {
      final saved = ref.read(milestonesByGoalProvider)[initial.id] ?? const [];
      for (final milestone in saved) {
        _steps.add(_StepField(id: milestone.id, text: milestone.title));
      }
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    for (final step in _steps) {
      step.controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = ref.read(todayDateProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate ?? today,
      firstDate: DateTime(today.year - 1),
      lastDate: DateTime(today.year + 10),
    );
    if (picked != null) setState(() => _targetDate = picked);
  }

  Future<void> _addCategory() async {
    final id = await showPlannerCategoryEditor(context);
    if (id != null && mounted) setState(() => _category = id);
  }

  void _removeStep(int index) {
    final step = _steps.removeAt(index);
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => step.controller.dispose(),
    );
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final id = await ref
        .read(goalsRepositoryProvider)
        .saveGoal(
          id: widget.initial?.id,
          title: _title.text,
          note: _note.text,
          category: _category,
          targetDate: _targetDate,
          milestones: [
            for (final step in _steps)
              if (step.controller.text.trim().isNotEmpty)
                MilestoneDraft(id: step.id, title: step.controller.text),
          ],
        );
    if (mounted) Navigator.of(context).pop(id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = tokens.primaryAccent;
    final custom = ref.watch(plannerCustomCategoriesProvider).value ?? const [];
    final looks = plannerCategoryLooks(l10n, tokens, custom);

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
                widget.initial == null ? l10n.goalsNewGoal : l10n.goalsEdit,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (widget.template != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.goalsTemplateHint,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              PremiumTextField(
                controller: _title,
                labelText: l10n.goalsTitleLabel,
                hintText: l10n.goalsTitleHint,
                autofocus: widget.initial == null && widget.template == null,
                textInputAction: TextInputAction.next,
                validator: (value) => (value ?? '').trim().isEmpty
                    ? l10n.goalsTitleRequired
                    : null,
              ),
              sectionLabel(l10n.plannerCategory),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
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
                      selected: look.key == _category,
                      filledWhenSelected: true,
                      onTap: () => setState(() => _category = look.key),
                    ),
                  PremiumSelectablePill(
                    label: l10n.plannerNewCategory,
                    icon: Icons.add_rounded,
                    selected: false,
                    onTap: _addCategory,
                  ),
                ],
              ),
              sectionLabel(l10n.goalsTargetDate),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  PremiumSelectablePill(
                    label: l10n.goalsNoDate,
                    accent: accent,
                    selected: _targetDate == null,
                    onTap: () => setState(() => _targetDate = null),
                  ),
                  PremiumSelectablePill(
                    label: _targetDate == null
                        ? l10n.goalsPickDate
                        : MaterialLocalizations.of(
                            context,
                          ).formatMediumDate(_targetDate!),
                    icon: Icons.event_rounded,
                    accent: accent,
                    selected: _targetDate != null,
                    onTap: _pickDate,
                  ),
                ],
              ),
              sectionLabel(l10n.goalsMilestones),
              for (var i = 0; i < _steps.length; i++)
                Padding(
                  key: ObjectKey(_steps[i]),
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Row(
                    children: [
                      Expanded(
                        child: PremiumTextField(
                          controller: _steps[i].controller,
                          hintText: l10n.goalsMilestoneHint(
                            goalDigits(l10n, i + 1),
                          ),
                          textInputAction: TextInputAction.next,
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.goalsRemoveStep,
                        icon: Icon(
                          Icons.close_rounded,
                          color: tokens.textMuted,
                        ),
                        onPressed: () => _removeStep(i),
                      ),
                    ],
                  ),
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () => setState(() => _steps.add(_StepField())),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l10n.goalsAddMilestone),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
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
            ],
          ),
        ),
      ),
    );
  }
}
