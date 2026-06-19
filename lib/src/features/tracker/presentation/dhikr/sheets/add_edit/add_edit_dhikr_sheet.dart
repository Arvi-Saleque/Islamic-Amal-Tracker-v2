import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/database/app_database.dart';
import '../../../../../../core/database/database_enums.dart';
import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../data/tracker_repository.dart';
import '../../providers/selected_dhikr_date_controller.dart';
import 'dhikr_category_selector.dart';
import 'dhikr_sheet_actions.dart';
import 'dhikr_target_field.dart';
import 'dhikr_title_field.dart';
import '../../../../../routines/presentation/widgets/routine_helpers.dart';

class AddEditDhikrSheet extends ConsumerStatefulWidget {
  const AddEditDhikrSheet({super.key, this.item});

  final TrackerItem? item;

  @override
  ConsumerState<AddEditDhikrSheet> createState() => _AddEditDhikrSheetState();
}

class _AddEditDhikrSheetState extends ConsumerState<AddEditDhikrSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _targetController = TextEditingController();
  String? _selectedCategoryId;
  List<RoutineSlot> _selectedRoutineSlots = [];
  final _sessionTargetController = TextEditingController();
  bool _saving = false;

  bool get _isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item != null) {
      _titleController.text = item.title;
      _selectedCategoryId = item.categoryId;
      if (item.routineSlot != null) {
        _selectedRoutineSlots = item.routineSlot!
            .split(',')
            .map((s) => RoutineSlot.fromValue(s.trim()))
            .whereType<RoutineSlot>()
            .toList();
      }
      if (item.targetValue != null) {
        _targetController.text = item.targetValue!.round().toString();
      }
      if (item.sessionTarget != null) {
        _sessionTargetController.text = item.sessionTarget!.round().toString();
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _targetController.dispose();
    _sessionTargetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bottomPadding = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isEditing ? l10n.editDhikr : l10n.addDhikr,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.lg),
              DhikrTitleField(
                titleController: _titleController,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n.dhikrNameRequired;
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              DhikrTargetField(
                targetController: _targetController,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n
                        .targetCountInvalid; // Using targetCountInvalid as a required message since dhikr Target is now required
                  }
                  final parsed = int.tryParse(value.trim());
                  if (parsed == null || parsed <= 0) {
                    return l10n.targetCountInvalid;
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              DhikrCategorySelector(
                selectedCategoryId: _selectedCategoryId,
                onChanged: (value) =>
                    setState(() => _selectedCategoryId = value),
              ),
              const SizedBox(height: AppSpacing.md),
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.assignToRoutine,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: RoutineSlot.values.map((slot) {
                  final isSelected = _selectedRoutineSlots.contains(slot);
                  return FilterChip(
                    label: Text(routineSlotLabel(l10n, slot)),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedRoutineSlots.add(slot);
                        } else {
                          _selectedRoutineSlots.remove(slot);
                        }
                      });
                    },
                    selectedColor: context.tokens.primaryAccent.withValues(
                      alpha: 0.15,
                    ),
                    checkmarkColor: context.tokens.primaryAccent,
                  );
                }).toList(),
              ),
              if (_selectedRoutineSlots.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                DhikrTargetField(
                  targetController: _sessionTargetController,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty)
                      return null; // Optional
                    final parsed = int.tryParse(value.trim());
                    if (parsed == null || parsed <= 0) {
                      return l10n.targetCountInvalid;
                    }
                    return null;
                  },
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Text(
                    l10n.dhikrSessionTargetOptional,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              DhikrSheetActions(
                saving: _saving,
                onCancel: Navigator.of(context).pop,
                onSave: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final categories =
        ref
            .read(dhikrCategoriesProvider)
            .whenOrNull(data: (categories) => categories) ??
        [];
    final categoryId =
        _selectedCategoryId ??
        (categories.isEmpty ? null : categories.first.id);

    if (categoryId == null) {
      return;
    }

    setState(() => _saving = true);

    final repository = ref.read(trackerRepositoryProvider);
    final item = widget.item;
    final targetText = _targetController.text.trim();
    final double? target = targetText.isEmpty
        ? null
        : int.tryParse(targetText)?.toDouble();

    final sessionTargetText = _sessionTargetController.text.trim();
    final double? sessionTarget = sessionTargetText.isEmpty
        ? null
        : int.tryParse(sessionTargetText)?.toDouble();

    String newItemId;
    if (item == null) {
      newItemId = await repository.createTrackerItem(
        section: TrackerSection.dhikr,
        categoryId: categoryId,
        title: _titleController.text.trim(),
        trackerType: TrackerType.counter,
        targetValue: target,
        sessionTarget: sessionTarget,
        unit: 'count',
        iconKey: 'repeat',
        colorToken: 'dhikr',
      );
    } else {
      await repository.updateTrackerItem(
        trackerItemId: item.id,
        categoryId: categoryId,
        title: _titleController.text.trim(),
        targetValue: target,
        sessionTarget: sessionTarget,
        unit: 'count',
        iconKey: item.iconKey,
        colorToken: item.colorToken,
      );
      newItemId = item.id;
    }

    await repository.updateTrackerItemRoutineSlots(
      trackerItemId: newItemId,
      slots: _selectedRoutineSlots,
    );

    if (mounted) {
      Navigator.of(context).pop();
    }
  }
}

Future<bool> showDhikrConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
}) async {
  final l10n = AppLocalizations.of(context);
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.archive),
        ),
      ],
    ),
  );

  return result ?? false;
}
