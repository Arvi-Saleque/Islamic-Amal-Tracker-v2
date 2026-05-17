part of '../reflection_screen.dart';

class AddEditReflectionSheet extends ConsumerStatefulWidget {
  const AddEditReflectionSheet({super.key, this.item});

  final TrackerItem? item;

  @override
  ConsumerState<AddEditReflectionSheet> createState() =>
      _AddEditReflectionSheetState();
}

class _AddEditReflectionSheetState
    extends ConsumerState<AddEditReflectionSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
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
    final categories = ref.watch(reflectionCategoriesProvider);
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
                _isEditing ? l10n.editReflection : l10n.addReflection,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: AppSpacing.lg),
              PremiumTextField(
                controller: _titleController,
                textInputAction: TextInputAction.next,
                labelText: l10n.reflectionName,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n.reflectionNameRequired;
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
                loading: () => PremiumLoadingCard(
                  accentColor: context.tokens.reflectionAccent,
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
            .read(reflectionCategoriesProvider)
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

    if (item == null) {
      await repository.createTrackerItem(
        section: TrackerSection.gunah,
        categoryId: categoryId,
        title: _titleController.text.trim(),
        trackerType: TrackerType.reflection,
        iconKey: 'lock',
        colorToken: 'warning',
      );
    } else {
      await repository.updateTrackerItem(
        trackerItemId: item.id,
        categoryId: categoryId,
        title: _titleController.text.trim(),
        iconKey: item.iconKey,
        colorToken: item.colorToken,
      );
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }
}

class LogReflectionSheet extends ConsumerStatefulWidget {
  const LogReflectionSheet({
    required this.date,
    required this.item,
    required this.log,
    super.key,
  });

  final DateTime date;
  final TrackerItem item;
  final GunahLog? log;

  @override
  ConsumerState<LogReflectionSheet> createState() => _LogReflectionSheetState();
}

class _LogReflectionSheetState extends ConsumerState<LogReflectionSheet> {
  final _resistanceController = TextEditingController();
  final _noteController = TextEditingController();
  late GunahStatus _status;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final log = widget.log;
    _status = _statusFromValue(log?.status);
    if (log?.resistanceCount != null) {
      _resistanceController.text = log!.resistanceCount.toString();
    }
    _noteController.text = log?.note ?? '';
  }

  @override
  void dispose() {
    _resistanceController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final bottomPadding = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.logReflection,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(widget.item.title),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.privateReflectionHint,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: AppLineHeights.normal,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            PremiumDropdownField<GunahStatus>(
              value: _status,
              labelText: l10n.reflectionStatus,
              items: GunahStatus.values,
              itemLabelBuilder: (status) => status.label(l10n),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _status = value);
                }
              },
            ),
            const SizedBox(height: AppSpacing.md),
            PremiumNumberField(
              controller: _resistanceController,
              labelText: l10n.resistanceCount,
            ),
            const SizedBox(height: AppSpacing.md),
            PremiumTextField(
              controller: _noteController,
              minLines: 3,
              maxLines: 5,
              labelText: l10n.privateNote,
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
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);

    final resistanceText = _resistanceController.text.trim();

    await ref
        .read(trackerRepositoryProvider)
        .setGunahReflection(
          trackerItemId: widget.item.id,
          date: widget.date,
          status: _status,
          resistanceCount: resistanceText.isEmpty
              ? null
              : int.parse(resistanceText),
          note: _noteController.text,
        );

    if (mounted) {
      Navigator.of(context).pop();
    }
  }
}

Future<void> _showAddReflectionSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => const AddEditReflectionSheet(),
  );
}

Future<void> _showReflectionLogSheet(
  BuildContext context,
  DateTime date,
  TrackerItem item,
  GunahLog? log,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => LogReflectionSheet(date: date, item: item, log: log),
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
