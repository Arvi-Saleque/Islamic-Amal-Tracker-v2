part of '../daily_amal_screen.dart';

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
                        onPressed: () => _showManageCategoriesSheet(context),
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
              _RoutineSlotRow(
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

Future<void> _showPresetSheet({
  required BuildContext context,
  required List<TrackerCategory> categories,
  required List<TrackerItem> existingItems,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _DailyAmalPresetSheet(
      categories: categories,
      existingItems: existingItems,
    ),
  );
}

class _DailyAmalPresetSheet extends ConsumerWidget {
  const _DailyAmalPresetSheet({
    required this.categories,
    required this.existingItems,
  });

  final List<TrackerCategory> categories;
  final List<TrackerItem> existingItems;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final packs = _presetPacks(l10n);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.presets,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpacing.lg),
          for (final pack in packs) ...[
            PremiumActionCard(
              icon: Icons.auto_awesome_rounded,
              title: pack.title,
              subtitle: pack.description,
              accent: context.tokens.amal,
              onTap: () => _applyPreset(context, ref, pack),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }

  Future<void> _applyPreset(
    BuildContext context,
    WidgetRef ref,
    _DailyAmalPresetPack pack,
  ) async {
    final l10n = AppLocalizations.of(context);
    final repository = ref.read(trackerRepositoryProvider);
    final categoryIdsByName = {
      for (final category in categories)
        category.name.toLowerCase(): category.id,
    };
    final existingTitles = {
      for (final item in existingItems) item.title.trim().toLowerCase(),
    };

    for (final presetItem in pack.items) {
      final normalizedTitle = presetItem.title.trim().toLowerCase();
      if (existingTitles.contains(normalizedTitle)) {
        continue;
      }

      final normalizedCategory = presetItem.categoryName.toLowerCase();
      final categoryId =
          categoryIdsByName[normalizedCategory] ??
          await repository.createCategory(
            section: TrackerSection.dailyAmal,
            name: presetItem.categoryName,
            iconKey: presetItem.iconKey,
            colorToken: 'amal',
          );
      categoryIdsByName[normalizedCategory] = categoryId;

      await repository.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: categoryId,
        title: presetItem.title,
        trackerType: TrackerType.boolean,
        iconKey: presetItem.iconKey,
        colorToken: 'amal',
      );
      existingTitles.add(normalizedTitle);
    }

    if (context.mounted) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text(l10n.presetAdded)));
    }
  }
}

List<_DailyAmalPresetPack> _presetPacks(AppLocalizations l10n) {
  return [
    _DailyAmalPresetPack(
      title: l10n.presetBeginnerDailyAmal,
      description: l10n.presetBeginnerDailyAmalDescription,
      items: [
        _DailyAmalPresetItem(
          title: l10n.presetUseMiswak,
          categoryName: l10n.presetCategoryMiswak,
          iconKey: 'checklist',
        ),
        _DailyAmalPresetItem(
          title: l10n.presetReadSurahMulk,
          categoryName: l10n.presetCategoryQuran,
          iconKey: 'menu_book',
        ),
        _DailyAmalPresetItem(
          title: l10n.presetMakeDuaForParents,
          categoryName: l10n.presetCategoryDua,
          iconKey: 'checklist',
        ),
      ],
    ),
    _DailyAmalPresetPack(
      title: l10n.presetSunnahRoutine,
      description: l10n.presetSunnahRoutineDescription,
      items: [
        _DailyAmalPresetItem(
          title: l10n.presetMorningAzkar,
          categoryName: l10n.presetCategoryMasnunAmal,
          iconKey: 'repeat',
        ),
        _DailyAmalPresetItem(
          title: l10n.presetEveningAzkar,
          categoryName: l10n.presetCategoryMasnunAmal,
          iconKey: 'repeat',
        ),
        _DailyAmalPresetItem(
          title: l10n.presetTwoRakahNafl,
          categoryName: l10n.presetCategoryNaflPrayer,
          iconKey: 'checklist',
        ),
      ],
    ),
    _DailyAmalPresetPack(
      title: l10n.presetQuranStarter,
      description: l10n.presetQuranStarterDescription,
      items: [
        _DailyAmalPresetItem(
          title: l10n.presetReadOnePageQuran,
          categoryName: l10n.presetCategoryQuran,
          iconKey: 'menu_book',
        ),
        _DailyAmalPresetItem(
          title: l10n.presetReviewShortSurah,
          categoryName: l10n.presetCategoryQuran,
          iconKey: 'menu_book',
        ),
        _DailyAmalPresetItem(
          title: l10n.presetListenQuranRecitation,
          categoryName: l10n.presetCategoryQuran,
          iconKey: 'menu_book',
        ),
      ],
    ),
  ];
}

class _DailyAmalPresetPack {
  const _DailyAmalPresetPack({
    required this.title,
    required this.description,
    required this.items,
  });

  final String title;
  final String description;
  final List<_DailyAmalPresetItem> items;
}

class _DailyAmalPresetItem {
  const _DailyAmalPresetItem({
    required this.title,
    required this.categoryName,
    required this.iconKey,
  });

  final String title;
  final String categoryName;
  final String iconKey;
}

class ManageDailyAmalCategoriesSheet extends ConsumerWidget {
  const ManageDailyAmalCategoriesSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final categories = ref.watch(dailyAmalScreenCategoriesProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.manageCategories,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              FilledButton.icon(
                onPressed: () => _showCategorySheet(context),
                icon: const Icon(Icons.add),
                label: Text(l10n.addCategory),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          categories.when(
            data: (categoryList) => Column(
              children: [
                for (final category in categoryList) ...[
                  _CategoryManagementTile(category: category),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
            ),
            error: (error, _) => PremiumErrorCard(message: error.toString()),
            loading: () => const PremiumLoadingCard(),
          ),
        ],
      ),
    );
  }

  Future<void> _showCategorySheet(
    BuildContext context, {
    TrackerCategory? category,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => AddEditDailyAmalCategorySheet(category: category),
    );
  }
}

class _CategoryManagementTile extends ConsumerWidget {
  const _CategoryManagementTile({required this.category});

  final TrackerCategory category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return PremiumListCard(
      leading: PremiumRoundIconBadge(
        icon: _iconForKey(category.iconKey),
        accent: tokens.amal,
        size: AppIconSizes.badge,
      ),
      title: category.name,
      subtitle: category.isDefault ? l10n.defaultCategory : null,
      accent: tokens.amal,
      trailing: PopupMenuButton<_DailyAmalItemAction>(
        tooltip: '',
        onSelected: (action) async {
          switch (action) {
            case _DailyAmalItemAction.edit:
              await showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                builder: (context) =>
                    AddEditDailyAmalCategorySheet(category: category),
              );
            case _DailyAmalItemAction.remove:
              final confirmed = await _showConfirmDialog(
                context: context,
                title: l10n.archiveCategoryTitle,
                message: l10n.archiveCategoryMessage(category.name),
              );
              if (confirmed) {
                await ref
                    .read(trackerRepositoryProvider)
                    .archiveCategory(category.id);
              }
            case _DailyAmalItemAction.reminder:
              break;
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            value: _DailyAmalItemAction.edit,
            child: Text(l10n.edit),
          ),
          PopupMenuItem(
            value: _DailyAmalItemAction.remove,
            child: Text(l10n.archive),
          ),
        ],
      ),
    );
  }
}

class AddEditDailyAmalCategorySheet extends ConsumerStatefulWidget {
  const AddEditDailyAmalCategorySheet({super.key, this.category});

  final TrackerCategory? category;

  @override
  ConsumerState<AddEditDailyAmalCategorySheet> createState() =>
      _AddEditDailyAmalCategorySheetState();
}

class _AddEditDailyAmalCategorySheetState
    extends ConsumerState<AddEditDailyAmalCategorySheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  bool _saving = false;

  bool get _isEditing => widget.category != null;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.category?.name ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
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
                _isEditing ? l10n.editCategory : l10n.addCategory,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: AppSpacing.lg),
              PremiumTextField(
                controller: _nameController,
                textInputAction: TextInputAction.done,
                labelText: l10n.categoryName,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n.categoryNameRequired;
                  }
                  return null;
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
                      onPressed: _saving ? null : _saveCategory,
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

  Future<void> _saveCategory() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _saving = true);

    final repository = ref.read(trackerRepositoryProvider);
    final category = widget.category;
    final name = _nameController.text.trim();

    if (category == null) {
      await repository.createCategory(
        section: TrackerSection.dailyAmal,
        name: name,
        iconKey: 'checklist',
        colorToken: 'amal',
      );
    } else {
      await repository.updateCategory(
        categoryId: category.id,
        name: name,
        iconKey: category.iconKey,
        colorToken: category.colorToken,
      );
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }
}

Future<void> _showManageCategoriesSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => const ManageDailyAmalCategoriesSheet(),
  );
}

TrackerCategory? _findCategory(List<TrackerCategory> categories, String id) {
  for (final category in categories) {
    if (category.id == id) {
      return category;
    }
  }
  return null;
}
