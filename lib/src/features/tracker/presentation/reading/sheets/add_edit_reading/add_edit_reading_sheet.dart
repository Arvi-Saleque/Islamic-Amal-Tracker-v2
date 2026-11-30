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
import '../../../../../routine_times/presentation/routine_time_targets.dart';
import '../../../../../../shared/widgets/layout/app_bottom_sheet.dart';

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
  late final RoutineTimeTargetsController _times = RoutineTimeTargetsController(
    item: widget.item,
    format: numberText,
  );
  bool _saving = false;
  bool _showMoreInfo = false;

  bool get _isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;

    if (item != null) {
      _titleController.text = item.title;
      _unit = readingUnitFromValue(item.unit);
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
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _targetController.dispose();
    _sourceController.dispose();
    _startController.dispose();
    _noteController.dispose();
    _times.dispose();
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
              RoutineTimeTargetsField(
                controller: _times,
                accent: context.tokens.readingAccent,
                fieldBuilder: (field) => PremiumTextField(
                  controller: field,
                  labelText: l10n.optionalTarget,
                  keyboardType: TextInputType.number,
                  prefixIcon: Icons.track_changes_rounded,
                ),
              ),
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

    final slotTargets = _times.targets(double.tryParse);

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

    await repository.setItemTimeKeys(
      trackerItemId: newItemId,
      keys: _times.keys,
    );

    if (mounted) {
      Navigator.of(context).pop();
    }
  }
}

Future<void> showAddReadingSheet(BuildContext context) {
  return showAppBottomSheet<void>(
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
