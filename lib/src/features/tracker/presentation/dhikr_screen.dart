import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl;

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../reminders/data/reminder_repository.dart';
import '../../reminders/presentation/reminder_sheet.dart';
import '../data/tracker_repository.dart';

final selectedDhikrDateProvider =
    NotifierProvider<_SelectedDhikrDateController, DateTime>(
      _SelectedDhikrDateController.new,
    );

class _SelectedDhikrDateController extends Notifier<DateTime> {
  @override
  DateTime build() => AppDateUtils.dateOnly(DateTime.now());

  void previousDay() {
    state = AppDateUtils.dateOnly(state.subtract(const Duration(days: 1)));
  }

  void nextDay() {
    state = AppDateUtils.dateOnly(state.add(const Duration(days: 1)));
  }

  void today() {
    state = AppDateUtils.dateOnly(DateTime.now());
  }
}

final selectedDhikrItemIdProvider =
    NotifierProvider<_SelectedDhikrItemController, String?>(
      _SelectedDhikrItemController.new,
    );

class _SelectedDhikrItemController extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String itemId) {
    state = itemId;
  }
}

final dhikrBootstrapProvider = FutureProvider<void>((ref) async {
  await ref.watch(databaseSeedProvider.future);
});

final dhikrItemsProvider = StreamProvider<List<TrackerItem>>((ref) {
  ref.watch(dhikrBootstrapProvider);
  return ref.watch(trackerRepositoryProvider).watchItems(TrackerSection.dhikr);
});

final dhikrCategoriesProvider = StreamProvider<List<TrackerCategory>>((ref) {
  ref.watch(dhikrBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchCategories(TrackerSection.dhikr);
});

final dhikrLogsProvider = StreamProvider.family<List<DhikrLog>, DateTime>((
  ref,
  date,
) {
  ref.watch(dhikrBootstrapProvider);
  return ref.watch(trackerRepositoryProvider).watchDhikrLogsForDate(date);
});

final dhikrReminderRulesProvider = StreamProvider<List<ReminderRule>>((ref) {
  ref.watch(dhikrBootstrapProvider);
  final items =
      ref.watch(dhikrItemsProvider).whenOrNull(data: (value) => value) ??
      const <TrackerItem>[];

  return ref
      .watch(reminderRepositoryProvider)
      .watchRulesForTargets(
        targetType: ReminderTargetType.trackerItem,
        targetIds: [for (final item in items) item.id],
      );
});

class DhikrScreen extends ConsumerWidget {
  const DhikrScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedDhikrDateProvider);
    final items = ref.watch(dhikrItemsProvider);
    final logs = ref.watch(dhikrLogsProvider(selectedDate));
    final categories = ref.watch(dhikrCategoriesProvider);
    final reminders = ref.watch(dhikrReminderRulesProvider);

    return Scaffold(
      backgroundColor: context.tokens.surfaceMuted,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: [
            _DhikrHeader(onAddPressed: () => _showAddDhikrSheet(context)),
            const SizedBox(height: AppSpacing.lg),
            _DhikrDateSwitcher(date: selectedDate),
            const SizedBox(height: AppSpacing.lg),
            items.when(
              data: (dhikrItems) => logs.when(
                data: (dhikrLogs) => categories.when(
                  data: (dhikrCategories) => _DhikrDashboard(
                    date: selectedDate,
                    items: dhikrItems,
                    logs: dhikrLogs,
                    categories: dhikrCategories,
                    reminders:
                        reminders.whenOrNull(data: (value) => value) ??
                        const <ReminderRule>[],
                    onAddPressed: () => _showAddDhikrSheet(context),
                  ),
                  error: (error, _) =>
                      _DhikrErrorCard(message: error.toString()),
                  loading: () => const _DhikrLoadingCard(),
                ),
                error: (error, _) => _DhikrErrorCard(message: error.toString()),
                loading: () => const _DhikrLoadingCard(),
              ),
              error: (error, _) => _DhikrErrorCard(message: error.toString()),
              loading: () => const _DhikrLoadingCard(),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddDhikrSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => const AddEditDhikrSheet(),
    );
  }
}

class _DhikrHeader extends StatelessWidget {
  const _DhikrHeader({required this.onAddPressed});

  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 112),
      child: Stack(
        children: [
          PositionedDirectional(
            top: -8,
            end: 0,
            child: Icon(
              Icons.brightness_3_rounded,
              size: 118,
              color: tokens.dhikr.withValues(alpha: 0.08),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tokens.dhikr.withValues(alpha: 0.12),
                  border: Border.all(
                    color: tokens.dhikr.withValues(alpha: 0.35),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: colorScheme.shadow.withValues(alpha: 0.08),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: SizedBox(
                  width: 76,
                  height: 76,
                  child: Icon(
                    Icons.motion_photos_on_rounded,
                    color: tokens.dhikr,
                    size: 42,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.dhikr,
                      style: textTheme.displaySmall?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.dhikrSubtitle,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _SquareIconButton(
                icon: Icons.add_rounded,
                tooltip: l10n.addDhikr,
                color: tokens.dhikr,
                onPressed: onAddPressed,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DhikrDateSwitcher extends ConsumerWidget {
  const _DhikrDateSwitcher({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final isToday = AppDateUtils.isSameDate(date, DateTime.now());

    return DecoratedBox(
      decoration: _panelDecoration(context, glow: false),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: [
            _SquareIconButton(
              icon: Icons.chevron_left_rounded,
              tooltip: l10n.previousDay,
              onPressed: () =>
                  ref.read(selectedDhikrDateProvider.notifier).previousDay(),
            ),
            Expanded(
              child: Column(
                children: [
                  Text(
                    isToday ? l10n.today : _shortDate(date),
                    style: textTheme.titleLarge?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    _longDate(context, date),
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (!isToday)
                    TextButton(
                      onPressed: () =>
                          ref.read(selectedDhikrDateProvider.notifier).today(),
                      child: Text(l10n.goToToday),
                    ),
                ],
              ),
            ),
            _SquareIconButton(
              icon: Icons.chevron_right_rounded,
              tooltip: l10n.nextDay,
              onPressed: () =>
                  ref.read(selectedDhikrDateProvider.notifier).nextDay(),
            ),
          ],
        ),
      ),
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
        _DhikrProgressCard(
          completedCount: totalCompleted,
          targetCount: totalTarget,
          completedItems: completedItems,
          totalItems: items.length,
        ),
        const SizedBox(height: AppSpacing.xl),
        if (items.isEmpty)
          _DhikrEmptyState(onAddPressed: onAddPressed)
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

class _DhikrProgressCard extends StatelessWidget {
  const _DhikrProgressCard({
    required this.completedCount,
    required this.targetCount,
    required this.completedItems,
    required this.totalItems,
  });

  final int completedCount;
  final int targetCount;
  final int completedItems;
  final int totalItems;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final progress = targetCount == 0
        ? 0.0
        : (completedCount / targetCount).clamp(0.0, 1.0);
    final percent = (progress * 100).round();

    return DecoratedBox(
      decoration: _panelDecoration(context, glow: true),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Stack(
          children: [
            PositionedDirectional(
              top: -18,
              end: -8,
              child: Icon(
                Icons.motion_photos_on_rounded,
                color: tokens.dhikr.withValues(alpha: 0.06),
                size: 128,
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _RoundBadge(
                      icon: Icons.auto_graph_rounded,
                      color: tokens.dhikr,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        l10n.dhikrProgress,
                        style: textTheme.titleMedium?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Text(
                      '$percent%',
                      style: textTheme.headlineSmall?.copyWith(
                        color: tokens.dhikr,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                RichText(
                  text: TextSpan(
                    style: textTheme.displaySmall?.copyWith(
                      color: tokens.dhikr,
                      fontWeight: FontWeight.w900,
                    ),
                    children: [
                      TextSpan(text: '$completedCount'),
                      if (targetCount > 0)
                        TextSpan(
                          text: '/$targetCount',
                          style: textTheme.headlineMedium?.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.totalDhikrToday,
                  style: textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: LinearProgressIndicator(
                    minHeight: 10,
                    value: progress,
                    color: tokens.dhikr,
                    backgroundColor: tokens.outlineSubtle,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    _MetricChip(
                      icon: Icons.check_circle_outline_rounded,
                      label: l10n.completed,
                      value: '$completedItems/$totalItems',
                      color: tokens.dhikr,
                    ),
                    _MetricChip(
                      icon: Icons.flag_rounded,
                      label: l10n.targetCount,
                      value: targetCount == 0 ? l10n.noTarget : '$targetCount',
                      color: tokens.dhikr,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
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

    return DecoratedBox(
      decoration: _counterDecoration(context),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            Row(
              children: [
                _RoundBadge(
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
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: LinearProgressIndicator(
                minHeight: 10,
                value: progress,
                color: tokens.dhikr,
                backgroundColor: tokens.outlineSubtle,
              ),
            ),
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
        _SquareIconButton(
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

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: selected
              ? tokens.dhikr.withValues(alpha: 0.68)
              : tokens.outlineSubtle,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onSelected,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              _RoundBadge(icon: _iconForKey(item.iconKey), color: tokens.dhikr),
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
                            size: 16,
                            color: tokens.dhikr,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _CountPill(
                completed: completed,
                target: target,
                selected: selected,
              ),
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
        ),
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
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: selected
            ? tokens.dhikr.withValues(alpha: 0.16)
            : tokens.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: tokens.outlineSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Text(
          target == 0 ? '$completed' : '$completed/$target',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: selected ? tokens.dhikr : colorScheme.onSurface,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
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
            await showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              builder: (context) => ReminderSheet(
                targetType: ReminderTargetType.trackerItem,
                targetId: item.id,
                title: item.title,
                accentColor: context.tokens.dhikr,
                icon: Icons.notifications_active_outlined,
                reminder: reminder,
              ),
            );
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
          value: _DhikrItemAction.remove,
          child: Text(l10n.archive),
        ),
      ],
    );
  }
}

enum _DhikrItemAction { edit, reminder, remove }

class _DhikrEmptyState extends StatelessWidget {
  const _DhikrEmptyState({required this.onAddPressed});

  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return DecoratedBox(
      decoration: _panelDecoration(context, glow: false),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _RoundBadge(
              icon: Icons.motion_photos_on_rounded,
              color: tokens.dhikr,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.noDhikrItems,
              style: textTheme.titleLarge?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.addFirstDhikr,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: onAddPressed,
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.addDhikr),
            ),
          ],
        ),
      ),
    );
  }
}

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
              TextFormField(
                controller: _titleController,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.dhikrName,
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n.dhikrNameRequired;
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _targetController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: l10n.optionalTarget,
                  border: const OutlineInputBorder(),
                ),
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
                error: (error, _) => _DhikrErrorCard(message: error.toString()),
                loading: () => const _DhikrLoadingCard(),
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

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: color.withValues(alpha: 0.42)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: AppSpacing.sm),
            Text(
              '$label: $value',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundBadge extends StatelessWidget {
  const _RoundBadge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.14),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: SizedBox(
        width: 44,
        height: 44,
        child: Icon(icon, color: color, size: 24),
      ),
    );
  }
}

class _SquareIconButton extends StatelessWidget {
  const _SquareIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final effectiveColor = color ?? tokens.dhikr;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onPressed,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: tokens.outlineSubtle),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: effectiveColor),
          ),
        ),
      ),
    );
  }
}

class _DhikrLoadingCard extends StatelessWidget {
  const _DhikrLoadingCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: CircularProgressIndicator(color: context.tokens.dhikr),
        ),
      ),
    );
  }
}

class _DhikrErrorCard extends StatelessWidget {
  const _DhikrErrorCard({required this.message});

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

BoxDecoration _panelDecoration(BuildContext context, {required bool glow}) {
  final colorScheme = Theme.of(context).colorScheme;
  final tokens = context.tokens;

  return BoxDecoration(
    color: colorScheme.surface,
    borderRadius: BorderRadius.circular(AppRadius.md),
    border: Border.all(color: tokens.dhikr.withValues(alpha: 0.35)),
    boxShadow: glow
        ? [
            BoxShadow(
              color: colorScheme.shadow.withValues(alpha: 0.08),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ]
        : null,
  );
}

BoxDecoration _counterDecoration(BuildContext context) {
  final colorScheme = Theme.of(context).colorScheme;
  final tokens = context.tokens;

  return BoxDecoration(
    color: tokens.dhikr.withValues(alpha: 0.08),
    borderRadius: BorderRadius.circular(AppRadius.lg),
    border: Border.all(color: tokens.dhikr.withValues(alpha: 0.58)),
    boxShadow: [
      BoxShadow(
        color: colorScheme.shadow.withValues(alpha: 0.08),
        blurRadius: 18,
        offset: const Offset(0, 6),
      ),
    ],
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

TrackerItem? _effectiveSelectedItem(List<TrackerItem> items, String? itemId) {
  if (items.isEmpty) {
    return null;
  }
  if (itemId != null) {
    for (final item in items) {
      if (item.id == itemId) {
        return item;
      }
    }
  }
  return items.first;
}

TrackerCategory? _findCategory(List<TrackerCategory> categories, String id) {
  for (final category in categories) {
    if (category.id == id) {
      return category;
    }
  }
  return null;
}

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
