import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../reminders/data/reminder_repository.dart';
import '../../reminders/presentation/reminder_sheet.dart';
import '../../routines/presentation/routines_screen.dart';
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

final dailyAmalReminderRulesProvider = StreamProvider<List<ReminderRule>>((
  ref,
) {
  ref.watch(dailyAmalBootstrapProvider);
  final items =
      ref.watch(dailyAmalItemsProvider).whenOrNull(data: (value) => value) ??
      const <TrackerItem>[];

  return ref
      .watch(reminderRepositoryProvider)
      .watchRulesForTargets(
        targetType: ReminderTargetType.trackerItem,
        targetIds: [for (final item in items) item.id],
      );
});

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
    final items = ref.watch(dailyAmalItemsProvider);
    final logs = ref.watch(dailyAmalLogsProvider);
    final categories = ref.watch(dailyAmalScreenCategoriesProvider);
    final reminders = ref.watch(dailyAmalReminderRulesProvider);

    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final canPop = Navigator.of(context).canPop();

    return PremiumPageScaffold(
      children: [
        PremiumScreenHeader(
          title: l10n.amal,
          subtitle: l10n.amalSubtitle,
          icon: Icons.checklist_rounded,
          accent: tokens.amalAccent,
          leading: canPop
              ? PremiumSquareIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: () => Navigator.of(context).maybePop(),
                )
              : null,
          trailing: PremiumSquareIconButton(
            icon: Icons.tune_rounded,
            tooltip: l10n.manageCategories,
            onPressed: () => _showHeaderMenu(context, ref),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        items.when(
          data: (dailyItems) {
            return logs.when(
              data: (dailyLogs) => categories.when(
                data: (dailyCategories) => _DailyAmalDashboard(
                  categories: dailyCategories,
                  items: dailyItems,
                  logs: dailyLogs,
                  reminders:
                      reminders.whenOrNull(data: (value) => value) ??
                      const <ReminderRule>[],
                  onAddPressed: () => _showAddDailyAmalSheet(context),
                ),
                error: (error, _) =>
                    PremiumErrorCard(message: error.toString()),
                loading: () => PremiumLoadingCard(accentColor: tokens.amal),
              ),
              error: (error, _) => PremiumErrorCard(message: error.toString()),
              loading: () => PremiumLoadingCard(accentColor: tokens.amal),
            );
          },
          error: (error, _) => PremiumErrorCard(message: error.toString()),
          loading: () => PremiumLoadingCard(accentColor: tokens.amal),
        ),
      ],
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

  Future<void> _showHeaderMenu(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final categories =
        ref
            .read(dailyAmalScreenCategoriesProvider)
            .whenOrNull(data: (value) => value) ??
        const <TrackerCategory>[];
    final items =
        ref.read(dailyAmalItemsProvider).whenOrNull(data: (value) => value) ??
        const <TrackerItem>[];

    final selection = await showModalBottomSheet<_DailyAmalHeaderAction>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.auto_awesome_rounded),
              title: Text(l10n.addFromPresets),
              onTap: () =>
                  Navigator.of(context).pop(_DailyAmalHeaderAction.presets),
            ),
            ListTile(
              leading: const Icon(Icons.tune_rounded),
              title: Text(l10n.manageCategories),
              onTap: () => Navigator.of(
                context,
              ).pop(_DailyAmalHeaderAction.manageCategories),
            ),
          ],
        ),
      ),
    );

    if (selection == null || !context.mounted) return;

    switch (selection) {
      case _DailyAmalHeaderAction.presets:
        await _showPresetSheet(
          context: context,
          categories: categories,
          existingItems: items,
        );
      case _DailyAmalHeaderAction.manageCategories:
        await _showManageCategoriesSheet(context);
    }
  }
}

enum _DailyAmalHeaderAction { presets, manageCategories }

class _DailyAmalDashboard extends ConsumerWidget {
  const _DailyAmalDashboard({
    required this.categories,
    required this.items,
    required this.logs,
    required this.reminders,
    required this.onAddPressed,
  });

  final List<TrackerCategory> categories;
  final List<TrackerItem> items;
  final List<DailyAmalLog> logs;
  final List<ReminderRule> reminders;
  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final selectedCategoryId = ref.watch(selectedDailyAmalCategoryProvider);
    final logsByItemId = {for (final log in logs) log.trackerItemId: log};
    final remindersByItemId = {
      for (final reminder in reminders) reminder.targetId: reminder,
    };
    final activeCategoryIds = items.map((item) => item.categoryId).toSet();
    final categoriesWithItems = categories
        .where((category) => activeCategoryIds.contains(category.id))
        .toList(growable: false);
    final effectiveSelectedCategoryId =
        selectedCategoryId != null &&
            activeCategoryIds.contains(selectedCategoryId)
        ? selectedCategoryId
        : null;
    final visibleItems = effectiveSelectedCategoryId == null
        ? items
        : items
              .where((item) => item.categoryId == effectiveSelectedCategoryId)
              .toList(growable: false);
    final totalCompleted = _completedCount(items, logsByItemId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (categoriesWithItems.isNotEmpty) ...[
          _CategoryFilterChips(
            categories: categoriesWithItems,
            selectedCategoryId: effectiveSelectedCategoryId,
            onSelected: (categoryId) {
              ref
                  .read(selectedDailyAmalCategoryProvider.notifier)
                  .select(categoryId);
            },
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        _buildDailyAmalProgressCard(
          context,
          completed: totalCompleted,
          total: items.length,
        ),
        const SizedBox(height: AppSpacing.xl),
        if (items.isEmpty)
          PremiumEmptyState(
            icon: Icons.checklist_outlined,
            title: l10n.noDailyAmalItems,
            body: l10n.addFirstAmal,
            accentColor: tokens.amal,
            action: _DailyAmalActionsRow(
              onAddPressed: onAddPressed,
              onPresetPressed: () => _showPresetSheet(
                context: context,
                categories: categories,
                existingItems: items,
              ),
            ),
          )
        else if (visibleItems.isEmpty)
          _NoItemsInCategoryCard()
        else
          for (var i = 0; i < visibleItems.length; i++)
            _TimelineAmalItem(
              item: visibleItems[i],
              category: _findCategory(categories, visibleItems[i].categoryId),
              isCompleted:
                  logsByItemId[visibleItems[i].id]?.isCompleted ?? false,
              isFirst: i == 0,
              isLast: i == visibleItems.length - 1,
              onEdit: () => _showEditItemSheet(context, visibleItems[i]),
              onReminder: () => _showReminderSheet(
                context,
                visibleItems[i],
                remindersByItemId[visibleItems[i].id],
              ),
              onRemove: () => _confirmRemoveItem(context, ref, visibleItems[i]),
              onChanged: (value) {
                ref
                    .read(trackerRepositoryProvider)
                    .setDailyAmalCompletion(
                      trackerItemId: visibleItems[i].id,
                      date: DateTime.now(),
                      isCompleted: value,
                    );
              },
            ),
        const SizedBox(height: AppSpacing.xl),
        SizedBox(
          width: double.infinity,
          child: PremiumPillButton(
            label: l10n.addNewAmal,
            onPressed: onAddPressed,
            accentColor: tokens.primaryAccent,
            leadingIcon: Icons.auto_awesome_rounded,
            trailingIcon: Icons.add_rounded,
          ),
        ),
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

  Future<void> _showReminderSheet(
    BuildContext context,
    TrackerItem item,
    ReminderRule? reminder,
  ) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (context) => ReminderSheet(
        targetType: ReminderTargetType.trackerItem,
        targetId: item.id,
        title: item.title,
        accentColor: context.tokens.amal,
        icon: Icons.notifications_active_outlined,
        reminder: reminder,
      ),
    );
  }

  Future<void> _confirmRemoveItem(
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

class _TimelineAmalItem extends StatelessWidget {
  const _TimelineAmalItem({
    required this.item,
    required this.category,
    required this.isCompleted,
    required this.isFirst,
    required this.isLast,
    required this.onEdit,
    required this.onReminder,
    required this.onRemove,
    required this.onChanged,
  });

  final TrackerItem item;
  final TrackerCategory? category;
  final bool isCompleted;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onEdit;
  final VoidCallback onReminder;
  final VoidCallback onRemove;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Timeline: connector + circular check
          SizedBox(
            width: 36,
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    width: 2,
                    color: isFirst
                        ? tokens.cardBackground.withValues(alpha: 0)
                        : tokens.outlineSubtle,
                  ),
                ),
                PremiumTimelineCheck(
                  isCompleted: isCompleted,
                  onTap: () => onChanged(!isCompleted),
                  accent: tokens.amal,
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: isLast
                        ? tokens.cardBackground.withValues(alpha: 0)
                        : tokens.outlineSubtle,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          // Item card
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: PremiumCard(
                selected: isCompleted,
                accent: tokens.amal,
                padding: const EdgeInsets.all(AppSpacing.md),
                onTap: () => onChanged(!isCompleted),
                onLongPress: onEdit,
                child: Row(
                  children: [
                    PremiumRoundIconBadge(
                      icon: _iconForKey(item.iconKey),
                      accent: tokens.amal,
                      size: AppIconSizes.badge,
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
                              decoration: isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                              decorationColor: tokens.amal,
                            ),
                          ),
                          if ((item.description ?? '').trim().isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              item.description!.trim(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                height: AppLineHeights.normal,
                              ),
                            ),
                          ],
                          if ((category?.name ?? '').isNotEmpty ||
                              item.reminderEnabled) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.xs,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if ((category?.name ?? '').isNotEmpty)
                                  Text(
                                    category!.name,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                if (item.reminderEnabled)
                                  Icon(
                                    Icons.notifications_active_outlined,
                                    size: AppIconSizes.sm,
                                    color: tokens.amal,
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    PremiumSelectablePill(
                      label: isCompleted ? l10n.done : l10n.pending,
                      selected: isCompleted,
                      accent: isCompleted
                          ? tokens.amal
                          : colorScheme.onSurfaceVariant,
                      icon: isCompleted
                          ? Icons.check_rounded
                          : Icons.schedule_rounded,
                      dense: true,
                    ),
                    PopupMenuButton<_DailyAmalItemAction>(
                      tooltip: '',
                      icon: Icon(
                        Icons.chevron_right_rounded,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      onSelected: (action) {
                        switch (action) {
                          case _DailyAmalItemAction.edit:
                            onEdit();
                          case _DailyAmalItemAction.reminder:
                            onReminder();
                          case _DailyAmalItemAction.remove:
                            onRemove();
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: _DailyAmalItemAction.edit,
                          child: Text(l10n.edit),
                        ),
                        PopupMenuItem(
                          value: _DailyAmalItemAction.reminder,
                          child: Text(l10n.reminder),
                        ),
                        PopupMenuItem(
                          value: _DailyAmalItemAction.remove,
                          child: Text(l10n.archive),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _DailyAmalItemAction { edit, reminder, remove }

class _RoutineSlotRow extends StatelessWidget {
  const _RoutineSlotRow({required this.slot, required this.onTap});
  final RoutineSlot? slot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final label = slot != null
        ? routineSlotLabel(l10n, slot!)
        : l10n.routineSlotNone;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            const Icon(Icons.schedule_outlined),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.routineSlotLabel,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          )),
                  Text(label,
                      style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }
}

Widget _buildDailyAmalProgressCard(
  BuildContext context, {
  required int completed,
  required int total,
}) {
  final l10n = AppLocalizations.of(context);
  final tokens = context.tokens;
  final progress = total == 0 ? 0.0 : completed / total;
  final percent = (progress * 100).round();

  return PremiumProgressCard(
    title: l10n.todaysProgress,
    subtitle: l10n.amongTotalAmal(total),
    progress: progress,
    icon: Icons.checklist_rounded,
    accent: tokens.amalAccent,
    valueLabel: '$percent%',
    metrics: [
      PremiumMetricChip(
        icon: Icons.check_circle_outline_rounded,
        label: l10n.completed,
        value: '$completed/$total',
        color: tokens.amalAccent,
      ),
      PremiumMetricChip(
        icon: Icons.favorite_border_rounded,
        label: l10n.onPathOfPleasure,
        color: tokens.secondaryAccent,
      ),
    ],
  );
}

class _DailyAmalActionsRow extends StatelessWidget {
  const _DailyAmalActionsRow({
    required this.onAddPressed,
    required this.onPresetPressed,
  });

  final VoidCallback onAddPressed;
  final VoidCallback onPresetPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final presetButton = OutlinedButton.icon(
      onPressed: onPresetPressed,
      icon: const Icon(Icons.auto_awesome_rounded),
      label: FittedBox(child: Text(l10n.addFromPresets)),
    );
    final addButton = FilledButton.icon(
      onPressed: onAddPressed,
      icon: const Icon(Icons.add),
      label: FittedBox(child: Text(l10n.addDailyAmal)),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 420) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              presetButton,
              const SizedBox(height: AppSpacing.sm),
              addButton,
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: presetButton),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: addButton),
          ],
        );
      },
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

    return SizedBox(
      height: 56,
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

          return PremiumCategoryChip(
            label: isAll ? l10n.all : category!.name,
            icon: isAll
                ? Icons.grid_view_rounded
                : _iconForKey(category!.iconKey),
            selected: selected,
            accent: context.tokens.amal,
            onSelected: (_) => onSelected(category?.id),
          );
        },
      ),
    );
  }
}

class _NoItemsInCategoryCard extends StatelessWidget {
  const _NoItemsInCategoryCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return PremiumCard(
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

int _completedCount(
  List<TrackerItem> items,
  Map<String, DailyAmalLog> logsByItemId,
) {
  return items
      .where((item) => logsByItemId[item.id]?.isCompleted ?? false)
      .length;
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
