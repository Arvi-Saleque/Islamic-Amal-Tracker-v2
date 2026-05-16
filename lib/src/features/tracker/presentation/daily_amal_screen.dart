import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../data/tracker_repository.dart';

final dailyAmalBootstrapProvider = FutureProvider<void>((ref) async {
  await ref.watch(databaseSeedProvider.future);
});

final dailyAmalItemsProvider = StreamProvider<List<TrackerItem>>((ref) {
  ref.watch(dailyAmalBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchItems(TrackerSection.dailyAmal);
});

final dailyAmalLogsProvider = StreamProvider<List<DailyAmalLog>>((ref) {
  ref.watch(dailyAmalBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchDailyAmalLogsForDate(DateTime.now());
});

final dailyAmalScreenCategoriesProvider = StreamProvider<List<TrackerCategory>>(
  (ref) {
    ref.watch(dailyAmalBootstrapProvider);
    return ref
        .watch(trackerRepositoryProvider)
        .watchCategories(TrackerSection.dailyAmal);
  },
);

final selectedDailyAmalCategoryProvider =
    NotifierProvider<_SelectedDailyAmalCategoryController, String?>(
      _SelectedDailyAmalCategoryController.new,
    );

class _SelectedDailyAmalCategoryController extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? categoryId) {
    state = categoryId;
  }
}

class DailyAmalScreen extends ConsumerWidget {
  const DailyAmalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final items = ref.watch(dailyAmalItemsProvider);
    final logs = ref.watch(dailyAmalLogsProvider);
    final categories = ref.watch(dailyAmalScreenCategoriesProvider);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddDailyAmalSheet(context),
        icon: const Icon(Icons.add),
        label: Text(l10n.addDailyAmal),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text(
              l10n.amal,
              style: textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.amalSubtitle,
              style: textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => _showManageCategoriesSheet(context),
                icon: const Icon(Icons.tune_rounded),
                label: Text(l10n.manageCategories),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            items.when(
              data: (dailyItems) {
                return logs.when(
                  data: (dailyLogs) => categories.when(
                    data: (dailyCategories) => _DailyAmalDashboard(
                      categories: dailyCategories,
                      items: dailyItems,
                      logs: dailyLogs,
                      onAddPressed: () => _showAddDailyAmalSheet(context),
                    ),
                    error: (error, _) => _ErrorCard(message: error.toString()),
                    loading: () => const _LoadingCard(),
                  ),
                  error: (error, _) => _ErrorCard(message: error.toString()),
                  loading: () => const _LoadingCard(),
                );
              },
              error: (error, _) => _ErrorCard(message: error.toString()),
              loading: () => const _LoadingCard(),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddDailyAmalSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => const AddDailyAmalSheet(),
    );
  }

  Future<void> _showManageCategoriesSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => const ManageDailyAmalCategoriesSheet(),
    );
  }
}

class _DailyAmalDashboard extends ConsumerWidget {
  const _DailyAmalDashboard({
    required this.categories,
    required this.items,
    required this.logs,
    required this.onAddPressed,
  });

  final List<TrackerCategory> categories;
  final List<TrackerItem> items;
  final List<DailyAmalLog> logs;
  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final selectedCategoryId = ref.watch(selectedDailyAmalCategoryProvider);
    final logsByItemId = {for (final log in logs) log.trackerItemId: log};
    final visibleItems = selectedCategoryId == null
        ? items
        : items
              .where((item) => item.categoryId == selectedCategoryId)
              .toList(growable: false);
    final totalCompleted = _completedCount(items, logsByItemId);
    final selectedCategory = selectedCategoryId == null
        ? null
        : _findCategory(categories, selectedCategoryId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DailyAmalProgressHero(completed: totalCompleted, total: items.length),
        const SizedBox(height: AppSpacing.lg),
        _CategoryFilterChips(
          categories: categories,
          selectedCategoryId: selectedCategoryId,
          onSelected: (categoryId) {
            ref
                .read(selectedDailyAmalCategoryProvider.notifier)
                .select(categoryId);
          },
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(
          l10n.categoryProgress,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final category in categories) ...[
          _CategoryProgressCard(
            category: category,
            stats: _categoryStats(category, items, logsByItemId),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        const SizedBox(height: AppSpacing.lg),
        Text(
          selectedCategory == null
              ? l10n.dailyChecklist
              : selectedCategory.name,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (items.isEmpty)
          _DailyAmalEmptyState(onAddPressed: onAddPressed)
        else if (visibleItems.isEmpty)
          _NoItemsInCategoryCard(onAddPressed: onAddPressed)
        else
          for (final item in visibleItems) ...[
            _DailyAmalItemCard(
              item: item,
              category: _findCategory(categories, item.categoryId),
              isCompleted: logsByItemId[item.id]?.isCompleted ?? false,
              onEdit: () => _showEditItemSheet(context, item),
              onArchive: () => _confirmArchiveItem(context, ref, item),
              onChanged: (value) {
                ref
                    .read(trackerRepositoryProvider)
                    .setDailyAmalCompletion(
                      trackerItemId: item.id,
                      date: DateTime.now(),
                      isCompleted: value ?? false,
                    );
              },
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        const SizedBox(height: 72),
      ],
    );
  }

  Future<void> _showEditItemSheet(BuildContext context, TrackerItem item) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => AddDailyAmalSheet(item: item),
    );
  }

  Future<void> _confirmArchiveItem(
    BuildContext context,
    WidgetRef ref,
    TrackerItem item,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await _showConfirmDialog(
      context: context,
      title: l10n.archiveItemTitle,
      message: l10n.archiveItemMessage(item.title),
    );

    if (confirmed) {
      await ref.read(trackerRepositoryProvider).archiveTrackerItem(item.id);
    }
  }
}

class _DailyAmalItemCard extends StatelessWidget {
  const _DailyAmalItemCard({
    required this.item,
    required this.category,
    required this.isCompleted,
    required this.onEdit,
    required this.onArchive,
    required this.onChanged,
  });

  final TrackerItem item;
  final TrackerCategory? category;
  final bool isCompleted;
  final VoidCallback onEdit;
  final VoidCallback onArchive;
  final ValueChanged<bool?> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: () => onChanged(!isCompleted),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isCompleted
                      ? tokens.amal.withValues(alpha: 0.16)
                      : tokens.surfaceMuted,
                  border: Border.all(
                    color: isCompleted ? tokens.amal : tokens.outlineSubtle,
                  ),
                ),
                child: Icon(
                  isCompleted ? Icons.check : _iconForKey(item.iconKey),
                  color: isCompleted
                      ? tokens.amal
                      : colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      category?.name ?? '',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Checkbox(
                value: isCompleted,
                onChanged: onChanged,
                activeColor: tokens.amal,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
              ),
              PopupMenuButton<_DailyAmalItemAction>(
                tooltip: '',
                onSelected: (action) {
                  switch (action) {
                    case _DailyAmalItemAction.edit:
                      onEdit();
                    case _DailyAmalItemAction.archive:
                      onArchive();
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: _DailyAmalItemAction.edit,
                    child: Text(AppLocalizations.of(context).edit),
                  ),
                  PopupMenuItem(
                    value: _DailyAmalItemAction.archive,
                    child: Text(AppLocalizations.of(context).archive),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _DailyAmalItemAction { edit, archive }

class _DailyAmalProgressHero extends StatelessWidget {
  const _DailyAmalProgressHero({required this.completed, required this.total});

  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final progress = total == 0 ? 0.0 : completed / total;
    final percent = (progress * 100).round();

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: tokens.outlineSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.todaysProgress,
                        style: textTheme.titleMedium?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      RichText(
                        text: TextSpan(
                          style: textTheme.headlineMedium?.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w800,
                          ),
                          children: [
                            TextSpan(text: '$completed'),
                            TextSpan(
                              text: '/$total ',
                              style: textTheme.headlineSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            TextSpan(
                              text: l10n.completed,
                              style: textTheme.titleMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: tokens.amal.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    child: Text(
                      '$percent%',
                      style: textTheme.headlineSmall?.copyWith(
                        color: tokens.amal,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: LinearProgressIndicator(
                minHeight: 10,
                value: progress,
                color: tokens.amal,
                backgroundColor: tokens.outlineSubtle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryFilterChips extends StatelessWidget {
  const _CategoryFilterChips({
    required this.categories,
    required this.selectedCategoryId,
    required this.onSelected,
  });

  final List<TrackerCategory> categories;
  final String? selectedCategoryId;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length + 1,
        separatorBuilder: (context, index) =>
            const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final isAll = index == 0;
          final category = isAll ? null : categories[index - 1];
          final selected = isAll
              ? selectedCategoryId == null
              : selectedCategoryId == category!.id;

          return ChoiceChip(
            selected: selected,
            onSelected: (_) => onSelected(category?.id),
            avatar: Icon(
              isAll ? Icons.grid_view_rounded : _iconForKey(category!.iconKey),
              size: 18,
              color: selected
                  ? tokens.amal
                  : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            label: Text(isAll ? l10n.all : category!.name),
          );
        },
      ),
    );
  }
}

class _CategoryProgressCard extends StatelessWidget {
  const _CategoryProgressCard({required this.category, required this.stats});

  final TrackerCategory category;
  final _CategoryStats stats;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: tokens.amal.withValues(alpha: 0.12),
                  foregroundColor: tokens.amal,
                  child: Icon(_iconForKey(category.iconKey)),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    category.name,
                    style: textTheme.titleMedium?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  '${stats.completed}/${stats.total}',
                  style: textTheme.titleMedium?.copyWith(
                    color: stats.total == 0
                        ? colorScheme.onSurfaceVariant
                        : tokens.amal,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: LinearProgressIndicator(
                minHeight: 8,
                value: stats.progress,
                color: tokens.amal,
                backgroundColor: tokens.outlineSubtle,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                l10n.categoryProgressValue(
                  stats.completed,
                  stats.total,
                  (stats.progress * 100).round(),
                ),
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoItemsInCategoryCard extends StatelessWidget {
  const _NoItemsInCategoryCard({required this.onAddPressed});

  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            Icon(Icons.inbox_outlined, color: colorScheme.onSurfaceVariant),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                l10n.noItemsInCategory,
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
            ),
            TextButton(onPressed: onAddPressed, child: Text(l10n.addDailyAmal)),
          ],
        ),
      ),
    );
  }
}

class _DailyAmalEmptyState extends StatelessWidget {
  const _DailyAmalEmptyState({required this.onAddPressed});

  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.checklist_outlined, color: tokens.amal),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.noDailyAmalItems,
              style: textTheme.titleLarge?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.addFirstAmal,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: onAddPressed,
              icon: const Icon(Icons.add),
              label: Text(l10n.addDailyAmal),
            ),
          ],
        ),
      ),
    );
  }
}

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
              TextFormField(
                controller: _titleController,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: l10n.itemName,
                  border: const OutlineInputBorder(),
                ),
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

                  return DropdownButtonFormField<String>(
                    initialValue: selectedValue,
                    decoration: InputDecoration(
                      labelText: l10n.category,
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      for (final category in categoryList)
                        DropdownMenuItem(
                          value: category.id,
                          child: Text(category.name),
                        ),
                    ],
                    onChanged: (value) {
                      setState(() => _selectedCategoryId = value);
                    },
                  );
                },
                error: (error, _) => _ErrorCard(message: error.toString()),
                loading: () => const _LoadingCard(),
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

    if (item == null) {
      await repository.createTrackerItem(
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
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }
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
            error: (error, _) => _ErrorCard(message: error.toString()),
            loading: () => const _LoadingCard(),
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
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: tokens.amal.withValues(alpha: 0.12),
          foregroundColor: tokens.amal,
          child: Icon(_iconForKey(category.iconKey)),
        ),
        title: Text(category.name),
        subtitle: category.isDefault
            ? Text(
                l10n.defaultCategory,
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              )
            : null,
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
              case _DailyAmalItemAction.archive:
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
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: _DailyAmalItemAction.edit,
              child: Text(l10n.edit),
            ),
            PopupMenuItem(
              value: _DailyAmalItemAction.archive,
              child: Text(l10n.archive),
            ),
          ],
        ),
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
              TextFormField(
                controller: _nameController,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: l10n.categoryName,
                  border: const OutlineInputBorder(),
                ),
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

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Center(child: CircularProgressIndicator()),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: colorScheme.error),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: colorScheme.onSurface),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

TrackerCategory? _findCategory(List<TrackerCategory> categories, String id) {
  for (final category in categories) {
    if (category.id == id) {
      return category;
    }
  }
  return null;
}

int _completedCount(
  List<TrackerItem> items,
  Map<String, DailyAmalLog> logsByItemId,
) {
  return items
      .where((item) => logsByItemId[item.id]?.isCompleted ?? false)
      .length;
}

_CategoryStats _categoryStats(
  TrackerCategory category,
  List<TrackerItem> items,
  Map<String, DailyAmalLog> logsByItemId,
) {
  final categoryItems = items
      .where((item) => item.categoryId == category.id)
      .toList(growable: false);
  final completed = _completedCount(categoryItems, logsByItemId);

  return _CategoryStats(completed: completed, total: categoryItems.length);
}

IconData _iconForKey(String iconKey) {
  return switch (iconKey) {
    'repeat' => Icons.repeat_rounded,
    'menu_book' => Icons.menu_book_rounded,
    'lock' => Icons.lock_outline_rounded,
    'school' => Icons.school_outlined,
    _ => Icons.checklist_rounded,
  };
}

class _CategoryStats {
  const _CategoryStats({required this.completed, required this.total});

  final int completed;
  final int total;

  double get progress => total == 0 ? 0 : completed / total;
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
