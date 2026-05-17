import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../../../data/tracker_repository.dart';
import '../providers/selected_dhikr_date_controller.dart';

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
  bool _saving = false;

  bool get _isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item != null) {
      _titleController.text = item.title;
      _selectedCategoryId = item.categoryId;
      if (item.targetValue != null) {
        _targetController.text = item.targetValue!.round().toString();
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final categories = ref.watch(dhikrCategoriesProvider);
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
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: AppSpacing.lg),
              PremiumTextField(
                controller: _titleController,
                textInputAction: TextInputAction.next,
                labelText: l10n.dhikrName,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n.dhikrNameRequired;
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              PremiumNumberField(
                controller: _targetController,
                labelText: l10n.optionalTarget,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return null;
                  }
                  final parsed = int.tryParse(value.trim());
                  if (parsed == null || parsed <= 0) {
                    return l10n.targetCountInvalid;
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

                  return PremiumDropdownField<String>(
                    value: selectedValue,
                    labelText: l10n.category,
                    items: [for (final category in categoryList) category.id],
                    itemLabelBuilder: (categoryId) => categoryList
                        .firstWhere((category) => category.id == categoryId)
                        .name,
                    onChanged: (value) {
                      setState(() => _selectedCategoryId = value);
                    },
                  );
                },
                error: (error, _) =>
                    PremiumErrorCard(message: error.toString()),
                loading: () => const PremiumLoadingCard(),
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
    final target = targetText.isEmpty ? null : int.parse(targetText).toDouble();

    if (item == null) {
      await repository.createTrackerItem(
        section: TrackerSection.dhikr,
        categoryId: categoryId,
        title: _titleController.text.trim(),
        trackerType: TrackerType.counter,
        targetValue: target,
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
        unit: 'count',
        iconKey: item.iconKey,
        colorToken: item.colorToken,
      );
    }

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
