import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/database/app_database.dart';
import '../../../../../../core/database/database_enums.dart';
import '../../../../../../core/database/routine_time_key.dart';
import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../data/tracker_repository.dart';
import '../../providers/selected_daily_amal_category_controller.dart';
import 'daily_amal_sheet_actions.dart';
import 'daily_amal_target_fields.dart';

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
  List<RoutineTimeKey> _selectedRoutineKeys = const [];
  List<RoutineTimeKey> _initialRoutineKeys = const [];
  bool _saving = false;
  bool _isInitialized = false;

  bool get _isEditing => widget.item != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      final item = widget.item;
      if (item != null) {
        _titleController.text = item.title;
        _selectedCategoryId = item.categoryId;
        // An item can be in several routine times; the chips show them all.
        _initialRoutineKeys = RoutineTimeKey.listFromValue(
          item.routineSlot,
        ).toList();
        _selectedRoutineKeys = _initialRoutineKeys;
      }
      _isInitialized = true;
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
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.lg),
              DailyAmalTargetFields(
                titleController: _titleController,
                categories: categories,
                selectedCategoryId: _selectedCategoryId,
                selectedRoutineKeys: _selectedRoutineKeys,
                onCategoryChanged: (value) {
                  setState(() => _selectedCategoryId = value);
                },
                onRoutineKeysChanged: (keys) {
                  setState(() => _selectedRoutineKeys = keys);
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              DailyAmalSheetActions(
                saving: _saving,
                onCancel: Navigator.of(context).pop,
                onSave: _saveItem,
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

    try {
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
          // Keep what this sheet does not edit (dua link, description,
          // routine order, preset keys).
          description: item.description,
          targetValue: item.targetValue,
          sessionTarget: item.sessionTarget,
          unit: item.unit,
          iconKey: item.iconKey,
          colorToken: item.colorToken,
          metadataJson: item.metadataJson,
        );
        newItemId = item.id;
      }

      if (RoutineTimeKey.joinValue(_selectedRoutineKeys) !=
          RoutineTimeKey.joinValue(_initialRoutineKeys)) {
        await repository.setItemTimeKeys(
          trackerItemId: newItemId,
          keys: _selectedRoutineKeys,
        );
      }

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }
}
