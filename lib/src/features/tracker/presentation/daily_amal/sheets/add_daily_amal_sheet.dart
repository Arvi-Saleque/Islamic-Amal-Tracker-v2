import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../../../../routines/presentation/routines_screen.dart';
import '../../../data/tracker_repository.dart';
import '../providers/selected_daily_amal_category_controller.dart';
import '../widgets/routine_slot_row.dart';
import 'manage_daily_amal_categories_sheet.dart';

class AddDailyAmalSheet extends ConsumerStatefulWidget {
  const AddDailyAmalSheet({super.key, this.item});

  final TrackerItem? item;

  @override
  ConsumerState<AddDailyAmalSheet> createState() => _AddDailyAmalSheetState();
}

class _AddDailyAmalSheetState extends ConsumerState<AddDailyAmalSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  String? _selectedCategoryId;
  RoutineSlot? _selectedRoutineSlot;
  bool _saving = false;

  bool get _isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item != null) {
      _titleController.text = item.title;
      _selectedCategoryId = item.categoryId;
      _selectedRoutineSlot = RoutineSlot.fromValue(item.routineSlot);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final categories = ref.watch(dailyAmalScreenCategoriesProvider);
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
                _isEditing ? l10n.editDailyAmal : l10n.addDailyAmal,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: AppSpacing.lg),
              PremiumTextField(
                controller: _titleController,
                textInputAction: TextInputAction.done,
                labelText: l10n.itemName,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n.itemNameRequired;
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              categories.when(
                data: (categoryList) {
                  final selectedValue =
                      _selectedCategoryId ??
                      (categoryList.isEmpty ? null : categoryList.first.id);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PremiumDropdownField<String>(
                        value: selectedValue,
                        labelText: l10n.category,
                        items: [
                          for (final category in categoryList) category.id,
                        ],
                        itemLabelBuilder: (categoryId) => categoryList
                            .firstWhere((category) => category.id == categoryId)
                            .name,
                        onChanged: (value) {
                          setState(() => _selectedCategoryId = value);
                        },
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      TextButton.icon(
                        onPressed: () =>
                            showManageDailyAmalCategoriesSheet(context),
                        icon: const Icon(Icons.tune_rounded),
                        label: Text(l10n.manageCategories),
                      ),
                    ],
                  );
                },
                error: (error, _) =>
                    PremiumErrorCard(message: error.toString()),
                loading: () => const PremiumLoadingCard(),
              ),
              const SizedBox(height: AppSpacing.md),
              RoutineSlotRow(
                slot: _selectedRoutineSlot,
                onTap: () async {
                  final result = await showRoutineSlotPickerDialog(
                    context: context,
                    currentSlot: _selectedRoutineSlot,
                  );
                  if (result != null) {
                    setState(() => _selectedRoutineSlot = result.slot);
                  }
                },
              ),
              const SizedBox(height: AppSpacing.lg),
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
                      onPressed: _saving ? null : _saveItem,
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

  Future<void> _saveItem() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final categories =
        ref
            .read(dailyAmalScreenCategoriesProvider)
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

    String newItemId;
    if (item == null) {
      newItemId = await repository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: categoryId,
        title: _titleController.text.trim(),
        trackerType: TrackerType.boolean,
        iconKey: 'checklist',
        colorToken: 'amal',
      );
    } else {
      await repository.updateTrackerItem(
        trackerItemId: item.id,
        categoryId: categoryId,
        title: _titleController.text.trim(),
        iconKey: item.iconKey,
        colorToken: item.colorToken,
      );
      newItemId = item.id;
    }

    await repository.updateTrackerItemRoutineSlot(
      trackerItemId: newItemId,
      slot: _selectedRoutineSlot,
    );

    if (mounted) {
      Navigator.of(context).pop();
    }
  }
}
