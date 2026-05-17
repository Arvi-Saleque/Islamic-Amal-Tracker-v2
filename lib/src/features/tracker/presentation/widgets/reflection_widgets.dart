part of '../reflection_screen.dart';

class _ReflectionDateSwitcher extends ConsumerWidget {
  const _ReflectionDateSwitcher({required this.date});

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
          ref.read(selectedReflectionDateProvider.notifier).previousDay(),
      onNext: () => ref.read(selectedReflectionDateProvider.notifier).nextDay(),
      showTodayButton: !isToday,
      todayLabel: l10n.goToToday,
      onToday: () => ref.read(selectedReflectionDateProvider.notifier).today(),
    );
  }
}

class _ReflectionDashboard extends StatelessWidget {
  const _ReflectionDashboard({
    required this.date,
    required this.items,
    required this.logs,
    required this.categories,
    required this.reminders,
    required this.onAddPressed,
  });

  final DateTime date;
  final List<TrackerItem> items;
  final List<GunahLog> logs;
  final List<TrackerCategory> categories;
  final List<ReminderRule> reminders;
  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final logsByItemId = {for (final log in logs) log.trackerItemId: log};
    final remindersByItemId = {
      for (final reminder in reminders) reminder.targetId: reminder,
    };
    final supportiveCount = logs.where((log) {
      final status = _statusFromValue(log.status);
      return status == GunahStatus.cleanDay ||
          status == GunahStatus.resisted ||
          status == GunahStatus.repented;
    }).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildReflectionProgressCard(
          context,
          supportiveCount: supportiveCount,
          totalItems: items.length,
        ),
        const SizedBox(height: AppSpacing.xl),
        if (items.isEmpty)
          PremiumEmptyState(
            icon: Icons.shield_outlined,
            title: l10n.noReflectionItems,
            body: l10n.addFirstReflection,
            accentColor: context.tokens.reflectionAccent,
            action: FilledButton.icon(
              onPressed: onAddPressed,
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.addReflection),
            ),
          )
        else ...[
          _ReflectionListTitle(onAddPressed: onAddPressed),
          const SizedBox(height: AppSpacing.md),
          for (final item in items) ...[
            _ReflectionItemCard(
              date: date,
              item: item,
              log: logsByItemId[item.id],
              category: _findCategory(categories, item.categoryId),
              reminder: remindersByItemId[item.id],
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ],
    );
  }
}

Widget _buildReflectionProgressCard(
  BuildContext context, {
  required int supportiveCount,
  required int totalItems,
}) {
  final l10n = AppLocalizations.of(context);
  final tokens = context.tokens;
  final progress = totalItems == 0
      ? 0.0
      : (supportiveCount / totalItems).clamp(0.0, 1.0);
  final percent = (progress * 100).round();

  return PremiumProgressCard(
    title: l10n.reflectionProgress,
    subtitle: l10n.supportiveReflectionToday,
    progress: progress,
    icon: Icons.auto_graph_rounded,
    accent: tokens.reflectionAccent,
    valueLabel: '$percent%',
    heroValue: '$supportiveCount',
    heroSuffix: '/$totalItems',
    heroLabel: l10n.supportiveReflectionToday,
    backgroundIcon: Icons.shield_outlined,
  );
}

class _ReflectionListTitle extends StatelessWidget {
  const _ReflectionListTitle({required this.onAddPressed});

  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return Row(
      children: [
        Text(
          l10n.reflectionList,
          style: textTheme.titleLarge?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w900,
          ),
        ),
        const Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Divider(),
          ),
        ),
        IconButton(
          onPressed: onAddPressed,
          icon: Icon(Icons.add_circle_rounded, color: tokens.reflectionAccent),
          tooltip: l10n.addReflection,
        ),
      ],
    );
  }
}

class _ReflectionItemCard extends StatelessWidget {
  const _ReflectionItemCard({
    required this.date,
    required this.item,
    required this.log,
    required this.category,
    required this.reminder,
  });

  final DateTime date;
  final TrackerItem item;
  final GunahLog? log;
  final TrackerCategory? category;
  final ReminderRule? reminder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final status = _statusFromValue(log?.status);

    return PremiumCard(
      onTap: () => _showReflectionLogSheet(context, date, item, log),
      padding: const EdgeInsets.all(AppSpacing.md),
      glow: true,
      child: Row(
        children: [
          PremiumRoundBadge(
            icon: Icons.shield_outlined,
            color: tokens.reflectionAccent,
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
                      category?.name ?? l10n.reflection,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (item.reminderEnabled)
                      Icon(
                        Icons.notifications_active_outlined,
                        size: AppIconSizes.sm,
                        color: tokens.reflectionAccent,
                      ),
                  ],
                ),
                if (log?.note != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    log!.note!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          _StatusPill(status: status),
          _ReflectionItemMenu(item: item, reminder: reminder),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final GunahStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final marked = status != GunahStatus.notMarked;

    return PremiumSelectablePill(
      label: status.label(l10n),
      selected: marked,
      accent: tokens.reflectionAccent,
      dense: true,
    );
  }
}

class _ReflectionItemMenu extends StatelessWidget {
  const _ReflectionItemMenu({required this.item, required this.reminder});

  final TrackerItem item;
  final ReminderRule? reminder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PopupMenuButton<_ReflectionItemAction>(
      tooltip: '',
      onSelected: (action) async {
        switch (action) {
          case _ReflectionItemAction.edit:
            await showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              builder: (context) => AddEditReflectionSheet(item: item),
            );
          case _ReflectionItemAction.reminder:
            await showDialog<void>(
              context: context,
              barrierDismissible: true,
              builder: (context) => ReminderSheet(
                targetType: ReminderTargetType.trackerItem,
                targetId: item.id,
                title: item.title,
                accentColor: context.tokens.reflectionAccent,
                icon: Icons.notifications_active_outlined,
                reminder: reminder,
              ),
            );
          case _ReflectionItemAction.routine:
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
          case _ReflectionItemAction.remove:
            final confirmed = await _showConfirmDialog(
              context: context,
              title: l10n.removeReflectionTitle,
              message: l10n.removeReflectionMessage(item.title),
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
        PopupMenuItem(
          value: _ReflectionItemAction.edit,
          child: Text(l10n.edit),
        ),
        PopupMenuItem(
          value: _ReflectionItemAction.reminder,
          child: Text(l10n.reminder),
        ),
        PopupMenuItem(
          value: _ReflectionItemAction.routine,
          child: Text(l10n.assignToRoutine),
        ),
        PopupMenuItem(
          value: _ReflectionItemAction.remove,
          child: Text(l10n.archive),
        ),
      ],
    );
  }
}

enum _ReflectionItemAction { edit, reminder, routine, remove }

String _shortDate(DateTime date) {
  return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

String _longDate(BuildContext context, DateTime date) {
  return intl.DateFormat.yMMMMEEEEd(
    AppLocalizations.of(context).localeName,
  ).format(date);
}

GunahStatus _statusFromValue(String? value) {
  for (final status in GunahStatus.values) {
    if (status.value == value) {
      return status;
    }
  }
  return GunahStatus.notMarked;
}

extension _GunahStatusLabel on GunahStatus {
  String label(AppLocalizations l10n) {
    return switch (this) {
      GunahStatus.notMarked => l10n.notMarked,
      GunahStatus.cleanDay => l10n.cleanDay,
      GunahStatus.resisted => l10n.resisted,
      GunahStatus.struggled => l10n.struggled,
      GunahStatus.repented => l10n.repented,
      GunahStatus.needsReflection => l10n.needsReflection,
    };
  }
}
