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
import '../../../../../../shared/widgets/premium_widgets.dart';
import '../../../../../../core/utils/app_number_formatter.dart';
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
  final Map<RoutineSlot, TextEditingController> _slotTargetControllers = {};
  bool _saving = false;

  bool get _isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;

    // Initialize slot controllers
    final targets = item?.slotTargets ?? const {};
    for (final slot in RoutineSlot.values) {
      final val = targets[slot.value];
      _slotTargetControllers[slot] = TextEditingController(
        text: val != null ? val.round().toString() : '',
      );
    }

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
      // Fallback for sessionTarget if no slot-specific targets exist
      if (item.sessionTarget != null && targets.isEmpty) {
        for (final slot in _selectedRoutineSlots) {
          _slotTargetControllers[slot]?.text = item.sessionTarget!
              .round()
              .toString();
        }
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _targetController.dispose();
    for (final controller in _slotTargetControllers.values) {
      controller.dispose();
    }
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
                    return null; // target is optional
                  }
                  final normalized = AppNumberFormatter.normalizeDigits(
                    value.trim(),
                  );
                  final parsed = int.tryParse(normalized);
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
                Text(
                  l10n.dhikrSessionTargetOptional,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: AppSpacing.sm),
                ..._selectedRoutineSlots.map((slot) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Row(
                      children: [
                        Icon(
                          routineSlotIcon(slot),
                          size: 20,
                          color: context.tokens.primaryAccent,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            routineSlotLabel(l10n, slot),
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w500),
                          ),
                        ),
                        const SizedBox(width: 16),
                        SizedBox(
                          width: 140,
                          child: PremiumNumberField(
                            controller: _slotTargetControllers[slot]!,
                            labelText: l10n.optionalTarget,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty)
                                return null;
                              final normalized =
                                  AppNumberFormatter.normalizeDigits(
                                    value.trim(),
                                  );
                              final parsed = int.tryParse(normalized);
                              if (parsed == null || parsed <= 0) {
                                return l10n.targetCountInvalid;
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                  );
                }),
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

    try {
      final repository = ref.read(trackerRepositoryProvider);
      final item = widget.item;
      final targetText = AppNumberFormatter.normalizeDigits(
        _targetController.text.trim(),
      );
      final double? target = targetText.isEmpty
          ? null
          : int.tryParse(targetText)?.toDouble();

      final Map<String, double> slotTargets = {};
      for (final slot in _selectedRoutineSlots) {
        final controller = _slotTargetControllers[slot];
        if (controller != null) {
          final text = AppNumberFormatter.normalizeDigits(
            controller.text.trim(),
          );
          if (text.isNotEmpty) {
            final parsed = int.tryParse(text);
            if (parsed != null && parsed > 0) {
              slotTargets[slot.value] = parsed.toDouble();
            }
          }
        }
      }

      final double? fallbackSessionTarget = slotTargets.values.firstOrNull;
      final metadataJson = buildMetadataWithSlotTargets(
        item?.metadataJson,
        slotTargets,
      );

      String newItemId;
      if (item == null) {
        newItemId = await repository.createTrackerItem(
          section: TrackerSection.dhikr,
          categoryId: categoryId,
          title: _titleController.text.trim(),
          trackerType: TrackerType.counter,
          targetValue: target,
          sessionTarget: fallbackSessionTarget,
          unit: 'count',
          iconKey: 'repeat',
          colorToken: 'dhikr',
          metadataJson: metadataJson.isEmpty ? null : metadataJson,
        );
      } else {
        await repository.updateTrackerItem(
          trackerItemId: item.id,
          categoryId: categoryId,
          title: _titleController.text.trim(),
          targetValue: target,
          sessionTarget: fallbackSessionTarget,
          unit: 'count',
          iconKey: item.iconKey,
          colorToken: item.colorToken,
          metadataJson: metadataJson.isEmpty ? null : metadataJson,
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
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }
}

Future<bool> showDhikrConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
}) async {
  final l10n = AppLocalizations.of(context);
  final result = await showPremiumConfirmDialog(
    context: context,
    title: title,
    content: message,
    cancelText: l10n.cancel,
    confirmText: l10n.archive,
    isDanger: true,
  );

  return result ?? false;
}
