part of '../daily_amal_screen.dart';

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
                  Text(
                    l10n.routineSlotLabel,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(label, style: Theme.of(context).textTheme.bodyMedium),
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
