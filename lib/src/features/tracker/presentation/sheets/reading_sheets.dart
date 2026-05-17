part of '../reading_screen.dart';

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
  String? _selectedCategoryId;
  ReadingUnit _unit = ReadingUnit.pages;
  bool _saving = false;

  bool get _isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item != null) {
      _titleController.text = item.title;
      _selectedCategoryId = item.categoryId;
      _unit = _unitFromValue(item.unit);
      if (item.targetValue != null) {
        _targetController.text = _numberText(item.targetValue!);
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
    final categories = ref.watch(readingCategoriesProvider);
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
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: AppSpacing.lg),
              PremiumTextField(
                controller: _titleController,
                textInputAction: TextInputAction.next,
                labelText: l10n.readingPlanName,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n.readingPlanNameRequired;
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              PremiumNumberField(
                controller: _targetController,
                labelText: l10n.targetValue,
                allowDecimal: true,
              ),
              const SizedBox(height: AppSpacing.md),
              PremiumDropdownField<ReadingUnit>(
                value: _unit,
                labelText: l10n.readingUnit,
                items: ReadingUnit.values,
                itemLabelBuilder: (unit) => unit.label(l10n),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _unit = value);
                  }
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
                loading: () => PremiumLoadingCard(
                  accentColor: context.tokens.readingAccent,
                ),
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
            .read(readingCategoriesProvider)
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
    final target = targetText.isEmpty ? null : double.tryParse(targetText);

    if (item == null) {
      await repository.createTrackerItem(
        section: TrackerSection.reading,
        categoryId: categoryId,
        title: _titleController.text.trim(),
        trackerType: TrackerType.readingProgress,
        targetValue: target,
        unit: _unit.value,
        iconKey: 'menu_book',
        colorToken: 'dua',
      );
    } else {
      await repository.updateTrackerItem(
        trackerItemId: item.id,
        categoryId: categoryId,
        title: _titleController.text.trim(),
        targetValue: target,
        unit: _unit.value,
        iconKey: item.iconKey,
        colorToken: item.colorToken,
      );
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }
}

class LogReadingSheet extends ConsumerStatefulWidget {
  const LogReadingSheet({
    required this.date,
    required this.item,
    required this.log,
    super.key,
  });

  final DateTime date;
  final TrackerItem item;
  final ReadingLog? log;

  @override
  ConsumerState<LogReadingSheet> createState() => _LogReadingSheetState();
}

class _LogReadingSheetState extends ConsumerState<LogReadingSheet> {
  final _formKey = GlobalKey<FormState>();
  final _completedController = TextEditingController();
  final _targetController = TextEditingController();
  final _sourceController = TextEditingController();
  final _startController = TextEditingController();
  final _endController = TextEditingController();
  final _durationController = TextEditingController();
  final _noteController = TextEditingController();
  late ReadingType _readingType;
  late ReadingUnit _unit;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final log = widget.log;
    _readingType = _readingTypeFromValue(log?.readingType);
    _unit = _unitFromValue(log?.unit ?? widget.item.unit);
    _completedController.text = _numberText(log?.completedValue ?? 0);
    final target = log?.targetValue ?? widget.item.targetValue;
    if (target != null) {
      _targetController.text = _numberText(target);
    }
    _sourceController.text = log?.sourceName ?? '';
    _startController.text = log?.startReference ?? '';
    _endController.text = log?.endReference ?? '';
    if (log?.durationMinutes != null) {
      _durationController.text = log!.durationMinutes.toString();
    }
    _noteController.text = log?.note ?? '';
  }

  @override
  void dispose() {
    _completedController.dispose();
    _targetController.dispose();
    _sourceController.dispose();
    _startController.dispose();
    _endController.dispose();
    _durationController.dispose();
    _noteController.dispose();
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
                l10n.logReading,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(widget.item.title),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: PremiumNumberField(
                      controller: _completedController,
                      labelText: l10n.completedValue,
                      allowDecimal: true,
                      validator: _requiredNumberValidator(context),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: PremiumNumberField(
                      controller: _targetController,
                      labelText: l10n.targetValue,
                      allowDecimal: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              PremiumDropdownField<ReadingUnit>(
                value: _unit,
                labelText: l10n.readingUnit,
                items: ReadingUnit.values,
                itemLabelBuilder: (unit) => unit.label(l10n),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _unit = value);
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),
              PremiumDropdownField<ReadingType>(
                value: _readingType,
                labelText: l10n.readingType,
                items: ReadingType.values,
                itemLabelBuilder: (type) => type.label(l10n),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _readingType = value);
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),
              PremiumTextField(
                controller: _sourceController,
                labelText: l10n.sourceName,
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: PremiumTextField(
                      controller: _startController,
                      labelText: l10n.startReference,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: PremiumTextField(
                      controller: _endController,
                      labelText: l10n.endReference,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              PremiumNumberField(
                controller: _durationController,
                labelText: l10n.durationMinutes,
              ),
              const SizedBox(height: AppSpacing.md),
              PremiumTextField(
                controller: _noteController,
                minLines: 2,
                maxLines: 4,
                labelText: l10n.readingNote,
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

  FormFieldValidator<String> _requiredNumberValidator(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return (value) {
      final parsed = double.tryParse(value?.trim() ?? '');
      if (parsed == null || parsed < 0) {
        return l10n.completedValueRequired;
      }
      return null;
    };
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _saving = true);

    final targetText = _targetController.text.trim();
    final durationText = _durationController.text.trim();

    await ref
        .read(trackerRepositoryProvider)
        .setReadingProgress(
          trackerItemId: widget.item.id,
          date: widget.date,
          readingType: _readingType,
          completedValue: double.parse(_completedController.text.trim()),
          targetValue: targetText.isEmpty ? null : double.tryParse(targetText),
          unit: _unit,
          sourceName: _sourceController.text,
          startReference: _startController.text,
          endReference: _endController.text,
          durationMinutes: durationText.isEmpty
              ? null
              : int.parse(durationText),
          note: _noteController.text,
        );

    if (mounted) {
      Navigator.of(context).pop();
    }
  }
}

Future<void> _showAddReadingSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => const AddEditReadingSheet(),
  );
}

Future<void> _showReadingLogSheet(
  BuildContext context,
  DateTime date,
  TrackerItem item,
  ReadingLog? log,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => LogReadingSheet(date: date, item: item, log: log),
  );
}

Future<bool> _showConfirmDialog({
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

TrackerCategory? _findCategory(List<TrackerCategory> categories, String id) {
  for (final category in categories) {
    if (category.id == id) {
      return category;
    }
  }
  return null;
}

double _targetFor(TrackerItem item, ReadingLog? log) {
  return log?.targetValue ?? item.targetValue ?? 0;
}
