part of '../dhikr_screen.dart';

class _DhikrDateSwitcher extends ConsumerWidget {
  const _DhikrDateSwitcher({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isToday = AppDateUtils.isSameDate(date, DateTime.now());

    return PremiumDateSwitcher(
      label: isToday ? l10n.today : _shortDate(date),
      sublabel: _longDate(context, date),
      previousTooltip: l10n.previousDay,
      nextTooltip: l10n.nextDay,
      onPrevious: () =>
          ref.read(selectedDhikrDateProvider.notifier).previousDay(),
      onNext: () => ref.read(selectedDhikrDateProvider.notifier).nextDay(),
      showTodayButton: !isToday,
      todayLabel: l10n.goToToday,
      onToday: () => ref.read(selectedDhikrDateProvider.notifier).today(),
    );
  }
}

class _DhikrDashboard extends ConsumerWidget {
  const _DhikrDashboard({
    required this.date,
    required this.items,
    required this.logs,
    required this.categories,
    required this.reminders,
    required this.onAddPressed,
  });

  final DateTime date;
  final List<TrackerItem> items;
  final List<DhikrLog> logs;
  final List<TrackerCategory> categories;
  final List<ReminderRule> reminders;
  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedItemId = ref.watch(selectedDhikrItemIdProvider);
    final logsByItemId = {for (final log in logs) log.trackerItemId: log};
    final remindersByItemId = {
      for (final reminder in reminders) reminder.targetId: reminder,
    };
    final effectiveItem = _effectiveSelectedItem(items, selectedItemId);
    final totalCompleted = logs.fold<int>(
      0,
      (sum, log) => sum + log.completedCount,
    );
    final totalTarget = items.fold<int>(
      0,
      (sum, item) => sum + _targetFor(item, logsByItemId[item.id]),
    );
    final completedItems = items.where((item) {
      final target = _targetFor(item, logsByItemId[item.id]);
      final completed = logsByItemId[item.id]?.completedCount ?? 0;
      return target > 0 && completed >= target;
    }).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDhikrProgressCard(
          context,
          completedCount: totalCompleted,
          targetCount: totalTarget,
          completedItems: completedItems,
          totalItems: items.length,
        ),
        const SizedBox(height: AppSpacing.xl),
        if (items.isEmpty)
          PremiumEmptyState(
            icon: Icons.motion_photos_on_rounded,
            title: AppLocalizations.of(context).noDhikrItems,
            body: AppLocalizations.of(context).addFirstDhikr,
            accentColor: context.tokens.dhikr,
            action: FilledButton.icon(
              onPressed: onAddPressed,
              icon: const Icon(Icons.add_rounded),
              label: Text(AppLocalizations.of(context).addDhikr),
            ),
          )
        else ...[
          if (effectiveItem != null) ...[
            _DhikrCounterPanel(
              date: date,
              item: effectiveItem,
              log: logsByItemId[effectiveItem.id],
              category: _findCategory(categories, effectiveItem.categoryId),
              reminder: remindersByItemId[effectiveItem.id],
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
          _DhikrListTitle(onAddPressed: onAddPressed),
          const SizedBox(height: AppSpacing.md),
          for (final item in items) ...[
            _DhikrItemCard(
              date: date,
              item: item,
              log: logsByItemId[item.id],
              category: _findCategory(categories, item.categoryId),
              reminder: remindersByItemId[item.id],
              selected: item.id == effectiveItem?.id,
              onSelected: () => ref
                  .read(selectedDhikrItemIdProvider.notifier)
                  .select(item.id),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ],
    );
  }
}

Widget _buildDhikrProgressCard(
  BuildContext context, {
  required int completedCount,
  required int targetCount,
  required int completedItems,
  required int totalItems,
}) {
  final l10n = AppLocalizations.of(context);
  final tokens = context.tokens;
  final progress = targetCount == 0
      ? 0.0
      : (completedCount / targetCount).clamp(0.0, 1.0);
  final percent = (progress * 100).round();

  return PremiumProgressCard(
    title: l10n.dhikrProgress,
    subtitle: l10n.totalDhikrToday,
    progress: progress,
    icon: Icons.auto_graph_rounded,
    accent: tokens.dhikr,
    valueLabel: '$percent%',
    heroValue: '$completedCount',
    heroSuffix: targetCount > 0 ? '/$targetCount' : null,
    heroLabel: l10n.totalDhikrToday,
    backgroundIcon: Icons.motion_photos_on_rounded,
    metrics: [
      PremiumMetricChip(
        icon: Icons.check_circle_outline_rounded,
        label: l10n.completed,
        value: '$completedItems/$totalItems',
        accent: tokens.dhikr,
      ),
      PremiumMetricChip(
        icon: Icons.flag_rounded,
        label: l10n.targetCount,
        value: targetCount == 0 ? l10n.noTarget : '$targetCount',
        accent: tokens.dhikr,
      ),
    ],
  );
}

class _DhikrCounterPanel extends ConsumerWidget {
  const _DhikrCounterPanel({
    required this.date,
    required this.item,
    required this.log,
    required this.category,
    required this.reminder,
  });

  final DateTime date;
  final TrackerItem item;
  final DhikrLog? log;
  final TrackerCategory? category;
  final ReminderRule? reminder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final completed = log?.completedCount ?? 0;
    final target = _targetFor(item, log);
    final progress = target == 0 ? 0.0 : (completed / target).clamp(0.0, 1.0);

    return PremiumPanel(
      accent: tokens.dhikr,
      background: tokens.dhikr.withValues(alpha: 0.08),
      child: Column(
        children: [
          Row(
            children: [
              PremiumRoundBadge(
                icon: _iconForKey(item.iconKey),
                color: tokens.dhikr,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: textTheme.headlineSmall?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      category?.name ?? l10n.dhikr,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              _DhikrItemMenu(item: item, reminder: reminder),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            '$completed',
            style: textTheme.displayLarge?.copyWith(
              color: tokens.dhikr,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            target == 0 ? l10n.noTarget : l10n.ofTarget(target),
            style: textTheme.titleMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          PremiumProgressBar(progress: progress, color: tokens.progressFill),
          const SizedBox(height: AppSpacing.xl),
          _CounterButtons(
            onMinusOne: () => _addCount(ref, -1),
            onPlusOne: () => _addCount(ref, 1),
            onPlusTen: () => _addCount(ref, 10),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: () => ref
                .read(trackerRepositoryProvider)
                .setDhikrCount(
                  trackerItemId: item.id,
                  date: date,
                  completedCount: 0,
                  targetCount: target == 0 ? null : target,
                ),
            icon: const Icon(Icons.refresh_rounded),
            label: Text(l10n.reset),
          ),
        ],
      ),
    );
  }

  Future<void> _addCount(WidgetRef ref, int amount) {
    final target = _targetFor(item, log);

    return ref
        .read(trackerRepositoryProvider)
        .addDhikrCount(
          trackerItemId: item.id,
          date: date,
          amount: amount,
          targetCount: target == 0 ? null : target,
        );
  }
}

class _CounterButtons extends StatelessWidget {
  const _CounterButtons({
    required this.onMinusOne,
    required this.onPlusOne,
    required this.onPlusTen,
  });

  final VoidCallback onMinusOne;
  final VoidCallback onPlusOne;
  final VoidCallback onPlusTen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return Row(
      children: [
        Expanded(
          child: _CounterButton(
            label: '-1',
            icon: Icons.remove_rounded,
            color: tokens.dhikr,
            onTap: onMinusOne,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          flex: 2,
          child: _CounterButton(
            label: l10n.plusOne,
            icon: Icons.add_rounded,
            color: tokens.dhikr,
            onTap: onPlusOne,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _CounterButton(
            label: '+10',
            icon: Icons.add_circle_outline_rounded,
            color: tokens.dhikr,
            onTap: onPlusTen,
          ),
        ),
      ],
    );
  }
}

class _CounterButton extends StatelessWidget {
  const _CounterButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return FilledButton.icon(
      onPressed: onTap,
      icon: Icon(icon),
      label: FittedBox(child: Text(label)),
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: colorScheme.onPrimary,
        minimumSize: const Size(0, 52),
      ),
    );
  }
}

class _DhikrListTitle extends StatelessWidget {
  const _DhikrListTitle({required this.onAddPressed});

  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return Row(
      children: [
        Expanded(
          child: Text(
            l10n.dhikrList,
            style: textTheme.headlineSmall?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        PremiumSquareIconButton(
          icon: Icons.add_rounded,
          tooltip: l10n.addDhikr,
          color: tokens.dhikr,
          onPressed: onAddPressed,
        ),
      ],
    );
  }
}

class _DhikrItemCard extends ConsumerWidget {
  const _DhikrItemCard({
    required this.date,
    required this.item,
    required this.log,
    required this.category,
    required this.reminder,
    required this.selected,
    required this.onSelected,
  });

  final DateTime date;
  final TrackerItem item;
  final DhikrLog? log;
  final TrackerCategory? category;
  final ReminderRule? reminder;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final completed = log?.completedCount ?? 0;
    final target = _targetFor(item, log);

    return PremiumCard(
      selected: selected,
      accent: tokens.dhikr,
      onTap: onSelected,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          PremiumRoundBadge(
            icon: _iconForKey(item.iconKey),
            color: tokens.dhikr,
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
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      category?.name ?? l10n.dhikr,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (item.reminderEnabled)
                      Icon(
                        Icons.notifications_active_outlined,
                        size: AppIconSizes.sm,
                        color: tokens.dhikr,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          _CountPill(completed: completed, target: target, selected: selected),
          const SizedBox(width: AppSpacing.xs),
          IconButton(
            onPressed: () => ref
                .read(trackerRepositoryProvider)
                .addDhikrCount(
                  trackerItemId: item.id,
                  date: date,
                  amount: 1,
                  targetCount: target == 0 ? null : target,
                ),
            icon: Icon(Icons.add_circle_rounded, color: tokens.dhikr),
            tooltip: l10n.plusOne,
          ),
        ],
      ),
    );
  }
}

class _CountPill extends StatelessWidget {
  const _CountPill({
    required this.completed,
    required this.target,
    required this.selected,
  });

  final int completed;
  final int target;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return PremiumSelectablePill(
      label: target == 0 ? '$completed' : '$completed/$target',
      selected: selected,
      accent: tokens.dhikr,
      dense: true,
    );
  }
}

class _DhikrItemMenu extends StatelessWidget {
  const _DhikrItemMenu({required this.item, required this.reminder});

  final TrackerItem item;
  final ReminderRule? reminder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PopupMenuButton<_DhikrItemAction>(
      tooltip: '',
      onSelected: (action) async {
        switch (action) {
          case _DhikrItemAction.edit:
            await showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              builder: (context) => AddEditDhikrSheet(item: item),
            );
          case _DhikrItemAction.reminder:
            await showDialog<void>(
              context: context,
              barrierDismissible: true,
              builder: (context) => ReminderSheet(
                targetType: ReminderTargetType.trackerItem,
                targetId: item.id,
                title: item.title,
                accentColor: context.tokens.dhikr,
                icon: Icons.notifications_active_outlined,
                reminder: reminder,
              ),
            );
          case _DhikrItemAction.routine:
            if (!context.mounted) return;
            final result = await showRoutineSlotPickerDialog(
              context: context,
              currentSlot: RoutineSlot.fromValue(item.routineSlot),
            );
            if (result != null && context.mounted) {
              await ProviderScope.containerOf(context, listen: false)
                  .read(trackerRepositoryProvider)
                  .updateTrackerItemRoutineSlot(
                    trackerItemId: item.id,
                    slot: result.slot,
                  );
            }
          case _DhikrItemAction.remove:
            final confirmed = await _showConfirmDialog(
              context: context,
              title: l10n.removeDhikrTitle,
              message: l10n.removeDhikrMessage(item.title),
            );
            if (confirmed && context.mounted) {
              await ProviderScope.containerOf(
                context,
                listen: false,
              ).read(trackerRepositoryProvider).archiveTrackerItem(item.id);
            }
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(value: _DhikrItemAction.edit, child: Text(l10n.edit)),
        PopupMenuItem(
          value: _DhikrItemAction.reminder,
          child: Text(l10n.reminder),
        ),
        PopupMenuItem(
          value: _DhikrItemAction.routine,
          child: Text(l10n.assignToRoutine),
        ),
        PopupMenuItem(
          value: _DhikrItemAction.remove,
          child: Text(l10n.archive),
        ),
      ],
    );
  }
}

enum _DhikrItemAction { edit, reminder, routine, remove }

int _targetFor(TrackerItem item, DhikrLog? log) {
  return log?.targetCount ?? item.targetValue?.round() ?? 0;
}

String _shortDate(DateTime date) {
  return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

String _longDate(BuildContext context, DateTime date) {
  return intl.DateFormat.yMMMMEEEEd(
    AppLocalizations.of(context).localeName,
  ).format(date);
}

IconData _iconForKey(String iconKey) {
  return switch (iconKey) {
    'repeat' => Icons.motion_photos_on_rounded,
    'menu_book' => Icons.menu_book_rounded,
    'lock' => Icons.lock_outline_rounded,
    'school' => Icons.school_outlined,
    _ => Icons.motion_photos_on_rounded,
  };
}
