import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/database/app_database.dart';
import '../../../../../../core/database/database_enums.dart';
import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';
import '../../../../data/tracker_repository.dart';
import '../../providers/selected_reading_date_controller.dart';
import '../../widgets/reading_helpers.dart';
import 'reading_sheet_actions.dart';
import 'reading_source_field.dart';
import 'reading_target_fields.dart';
import 'reading_title_field.dart';
import 'reading_type_selector.dart';
import '../../../../../routines/presentation/widgets/routine_helpers.dart';

class AddEditReadingSheet extends ConsumerStatefulWidget {
  const AddEditReadingSheet({super.key, this.item});

  final TrackerItem? item;

  @override
  ConsumerState<AddEditReadingSheet> createState() =>
      _AddEditReadingSheetState();
}

class _AddEditReadingSheetState extends ConsumerState<AddEditReadingSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _targetController = TextEditingController();
  final _sourceController = TextEditingController();
  final _startController = TextEditingController();
  final _noteController = TextEditingController();
  ReadingType _readingType = ReadingType.custom;
  ReadingUnit _unit = ReadingUnit.pages;
  List<RoutineSlot> _selectedRoutineSlots = [];
  final Map<RoutineSlot, TextEditingController> _slotTargetControllers = {};
  bool _saving = false;
  bool _showMoreInfo = false;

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
        text: val != null ? numberText(val) : '',
      );
    }

    if (item != null) {
      _titleController.text = item.title;
      _unit = readingUnitFromValue(item.unit);
      if (item.routineSlot != null) {
        _selectedRoutineSlots = item.routineSlot!
            .split(',')
            .map((s) => RoutineSlot.fromValue(s.trim()))
            .whereType<RoutineSlot>()
            .toList();
      }
      if (item.targetValue != null) {
        _targetController.text = numberText(item.targetValue!);
      }
      Map<String, dynamic> metadata = {};
      if (item.metadataJson != null && item.metadataJson!.isNotEmpty) {
        try {
          metadata = jsonDecode(item.metadataJson!) as Map<String, dynamic>;
          _sourceController.text = metadata['sourceName'] as String? ?? '';
          _startController.text = metadata['startReference'] as String? ?? '';
          _noteController.text = metadata['note'] as String? ?? '';
          // Fallback for sessionTarget if no slot-specific targets exist
          if (item.sessionTarget != null && targets.isEmpty) {
            for (final slot in _selectedRoutineSlots) {
              _slotTargetControllers[slot]?.text = numberText(item.sessionTarget!);
            }
          }
          if (_sourceController.text.isNotEmpty ||
              _startController.text.isNotEmpty ||
              _noteController.text.isNotEmpty) {
            _showMoreInfo = true;
          }
        } catch (_) {}
      }

      if (metadata['readingType'] != null) {
        _readingType = readingTypeFromValue(metadata['readingType'] as String?);
      } else {
        _readingType = inferReadingTypeForItem(item: item);
      }
    } else {
      for (final slot in RoutineSlot.values) {
        _slotTargetControllers[slot] = TextEditingController();
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _targetController.dispose();
    _sourceController.dispose();
    _startController.dispose();
    _noteController.dispose();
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
                _isEditing ? l10n.editReading : l10n.addReading,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.lg),
              ReadingTitleField(
                titleController: _titleController,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n.readingPlanNameRequired;
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              ReadingTargetFields(targetController: _targetController),
              const SizedBox(height: AppSpacing.md),
              ReadingUnitSelector(
                unit: _unit,
                onUnitChanged: (value) {
                  if (value != null) setState(() => _unit = value);
                },
              ),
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
                    selectedColor: context.tokens.readingAccent.withValues(
                      alpha: 0.15,
                    ),
                    checkmarkColor: context.tokens.readingAccent,
                  );
                }).toList(),
              ),
              if (_selectedRoutineSlots.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.dhikrSessionTargetOptional,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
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
                          color: context.tokens.readingAccent,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            routineSlotLabel(l10n, slot),
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        SizedBox(
                          width: 140,
                          child: PremiumTextField(
                            controller: _slotTargetControllers[slot]!,
                            labelText: l10n.optionalTarget,
                            keyboardType: TextInputType.number,
                            prefixIcon: Icons.track_changes_rounded,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
              const SizedBox(height: AppSpacing.md),
              if (!_showMoreInfo)
                Center(
                  child: TextButton.icon(
                    onPressed: () => setState(() => _showMoreInfo = true),
                    icon: const Icon(
                      Icons.add_circle_outline_rounded,
                      size: 20,
                    ),
                    label: Text(
                      Localizations.localeOf(context).languageCode == 'bn'
                          ? 'আরও তথ্য যোগ করুন'
                          : 'Add more info',
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: context.tokens.textSecondary,
                    ),
                  ),
                ),
              if (_showMoreInfo) ...[
                ReadingTypeSelector(
                  readingType: _readingType,
                  onTypeChanged: (value) {
                    if (value != null) setState(() => _readingType = value);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                ReadingSourceField(sourceController: _sourceController),
                const SizedBox(height: AppSpacing.md),
                PremiumTextField(
                  controller: _startController,
                  labelText: l10n.startReference,
                  hintText: l10n.startReferenceHint,
                  prefixIcon: Icons.bookmark_border_rounded,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.md),
                PremiumTextField(
                  controller: _noteController,
                  labelText: l10n.optionalNote,
                  prefixIcon: Icons.notes_rounded,
                  textInputAction: TextInputAction.done,
                  maxLines: 2,
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              ReadingSheetActions(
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
            .read(readingCategoriesProvider)
            .whenOrNull(data: (categories) => categories) ??
        [];

    final String categorySlug;
    switch (_readingType) {
      case ReadingType.quran:
        categorySlug = 'quran';
        break;
      case ReadingType.hadith:
        categorySlug = 'hadith';
        break;
      case ReadingType.tafsir:
        categorySlug = 'tafsir';
        break;
      case ReadingType.seerah:
        categorySlug = 'seerah';
        break;
      case ReadingType.islamicBook:
        categorySlug = 'islamic_book';
        break;
      case ReadingType.custom:
        categorySlug = 'custom';
        break;
    }
    final targetCategoryId = 'category_reading_$categorySlug';
    final categoryExists = categories.any((cat) => cat.id == targetCategoryId);
    final categoryId = categoryExists
        ? targetCategoryId
        : (categories.isNotEmpty ? categories.first.id : targetCategoryId);

    setState(() => _saving = true);

    final repository = ref.read(trackerRepositoryProvider);
    final item = widget.item;
    final targetText = _targetController.text.trim();
    final target = targetText.isEmpty ? null : double.tryParse(targetText);

    final Map<String, double> slotTargets = {};
    for (final slot in _selectedRoutineSlots) {
      final controller = _slotTargetControllers[slot];
      if (controller != null) {
        final text = controller.text.trim();
        if (text.isNotEmpty) {
          final parsed = double.tryParse(text);
          if (parsed != null && parsed > 0) {
            slotTargets[slot.value] = parsed;
          }
        }
      }
    }

    final double? fallbackSessionTarget = slotTargets.values.firstOrNull;

    final Map<String, dynamic> metadataMap = {
      'readingType': _readingType.value,
    };
    final sourceName = _sourceController.text.trim();
    final startRef = _startController.text.trim();
    final note = _noteController.text.trim();

    if (sourceName.isNotEmpty) {
      metadataMap['sourceName'] = sourceName;
    }
    if (startRef.isNotEmpty) {
      metadataMap['startReference'] = startRef;
    }
    if (note.isNotEmpty) {
      metadataMap['note'] = note;
    }
    if (slotTargets.isNotEmpty) {
      metadataMap['slot_targets'] = slotTargets;
    }

    final metadataJson = jsonEncode(metadataMap);

    String newItemId;
    if (item == null) {
      newItemId = await repository.createTrackerItem(
        section: TrackerSection.reading,
        categoryId: categoryId,
        title: _titleController.text.trim(),
        trackerType: TrackerType.readingProgress,
        targetValue: target,
        unit: _unit.value,
        sessionTarget: fallbackSessionTarget,
        iconKey: 'menu_book',
        colorToken: 'reading',
        metadataJson: metadataJson,
      );
    } else {
      await repository.updateTrackerItem(
        trackerItemId: item.id,
        categoryId: categoryId,
        title: _titleController.text.trim(),
        targetValue: target,
        sessionTarget: fallbackSessionTarget,
        unit: _unit.value,
        iconKey: item.iconKey,
        colorToken: 'reading',
        metadataJson: metadataJson,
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

Future<void> showAddReadingSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (context) => const AddEditReadingSheet(),
  );
}

Future<bool> showReadingConfirmDialog({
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
