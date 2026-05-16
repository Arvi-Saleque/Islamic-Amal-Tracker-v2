import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../reminders/data/reminder_notification_service.dart';
import '../../reminders/data/reminder_repository.dart';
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
    final tokens = context.tokens;

    return Scaffold(
      backgroundColor: tokens.surfaceMuted,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: [
            _DailyAmalHeader(
              onMenuPressed: () => _showHeaderMenu(context, ref),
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

class _DailyAmalHeader extends StatelessWidget {
  const _DailyAmalHeader({required this.onMenuPressed});

  final VoidCallback onMenuPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final canPop = Navigator.of(context).canPop();

    Widget circleButton({
      required IconData icon,
      required VoidCallback onPressed,
      String? tooltip,
    }) {
      return Material(
        color: colorScheme.surface,
        shape: const CircleBorder(),
        elevation: 0,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: tokens.outlineSubtle),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 20, color: colorScheme.onSurface),
          ),
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 44,
          height: 44,
          child: canPop
              ? circleButton(
                  icon: Icons.arrow_back_rounded,
                  onPressed: () => Navigator.of(context).maybePop(),
                )
              : null,
        ),
        Expanded(
          child: Column(
            children: [
              Text(
                l10n.amal,
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: tokens.amal,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.amalSubtitle,
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
        circleButton(icon: Icons.tune_rounded, onPressed: onMenuPressed),
      ],
    );
  }
}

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
        _DailyAmalProgressHero(completed: totalCompleted, total: items.length),
        const SizedBox(height: AppSpacing.xl),
        if (items.isEmpty)
          _DailyAmalEmptyState(
            onAddPressed: onAddPressed,
            onPresetPressed: () => _showPresetSheet(
              context: context,
              categories: categories,
              existingItems: items,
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
        _AddAmalPillButton(label: l10n.addNewAmal, onPressed: onAddPressed),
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
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) =>
          DailyAmalReminderSheet(item: item, reminder: reminder),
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

    final cardBg = isCompleted
        ? tokens.amal.withValues(alpha: 0.10)
        : colorScheme.surface;
    final cardBorder = isCompleted
        ? tokens.amal.withValues(alpha: 0.35)
        : tokens.outlineSubtle;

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
                    color: isFirst ? Colors.transparent : tokens.outlineSubtle,
                  ),
                ),
                _TimelineCheck(
                  isCompleted: isCompleted,
                  onTap: () => onChanged(!isCompleted),
                ),
                Expanded(
                  child: Container(
                    width: 2,
                    color: isLast ? Colors.transparent : tokens.outlineSubtle,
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
              child: Material(
                color: cardBg,
                elevation: 0,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  onTap: () => onChanged(!isCompleted),
                  onLongPress: onEdit,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      border: Border.all(color: cardBorder),
                    ),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        _ItemIconAvatar(
                          iconKey: item.iconKey,
                          color: tokens.amal,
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
                                        size: 16,
                                        color: tokens.amal,
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        _StatusPill(
                          label: isCompleted ? l10n.done : l10n.pending,
                          color: isCompleted
                              ? tokens.amal
                              : colorScheme.onSurfaceVariant,
                          icon: isCompleted
                              ? Icons.check_rounded
                              : Icons.schedule_rounded,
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
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineCheck extends StatelessWidget {
  const _TimelineCheck({required this.isCompleted, required this.onTap});

  final bool isCompleted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isCompleted ? tokens.amal : colorScheme.surface,
          border: Border.all(
            color: isCompleted ? tokens.amal : tokens.outlineSubtle,
            width: 2,
          ),
        ),
        child: isCompleted
            ? Icon(Icons.check_rounded, size: 18, color: colorScheme.onPrimary)
            : null,
      ),
    );
  }
}

class _ItemIconAvatar extends StatelessWidget {
  const _ItemIconAvatar({required this.iconKey, required this.color});

  final String iconKey;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.14),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      alignment: Alignment.center,
      child: Icon(_iconForKey(iconKey), color: color, size: 22),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.color,
    required this.icon,
  });

  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

enum _DailyAmalItemAction { edit, reminder, remove }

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

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colorScheme.surface, tokens.surfaceMuted],
        ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: tokens.amal.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: tokens.amal.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Decorative mosque silhouette on the right
          Positioned(
            right: -8,
            top: -8,
            bottom: -8,
            child: Opacity(
              opacity: 0.18,
              child: Icon(Icons.mosque_rounded, size: 140, color: tokens.amal),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  l10n.todaysProgress,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.titleSmall?.copyWith(
                                    color: colorScheme.onSurface,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.auto_awesome_rounded,
                                size: 14,
                                color: tokens.amal,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          RichText(
                            text: TextSpan(
                              style: textTheme.displaySmall?.copyWith(
                                color: tokens.amal,
                                fontWeight: FontWeight.w900,
                                height: 1.0,
                              ),
                              children: [
                                TextSpan(text: '$completed'),
                                TextSpan(
                                  text: '/$total ',
                                  style: textTheme.headlineMedium?.copyWith(
                                    color: tokens.amal.withValues(alpha: 0.65),
                                    fontWeight: FontWeight.w800,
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
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            l10n.amongTotalAmal(total),
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 132),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '$percent%',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.displaySmall?.copyWith(
                              color: tokens.amal,
                              fontWeight: FontWeight.w900,
                              height: 1.0,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  l10n.onPathOfPleasure,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.end,
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.favorite_border_rounded,
                                size: 14,
                                color: tokens.amal,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                _GradientProgressBar(progress: progress),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GradientProgressBar extends StatelessWidget {
  const _GradientProgressBar({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final clamped = progress.clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return SizedBox(
          height: 16,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Track
              Container(
                height: 10,
                margin: const EdgeInsets.symmetric(vertical: 3),
                decoration: BoxDecoration(
                  color: tokens.outlineSubtle,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
              ),
              // Fill
              FractionallySizedBox(
                widthFactor: clamped,
                child: Container(
                  height: 10,
                  margin: const EdgeInsets.symmetric(vertical: 3),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        tokens.amal.withValues(alpha: 0.85),
                        tokens.amal,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                ),
              ),
              // Star marker
              if (clamped > 0)
                Positioned(
                  left: (width * clamped) - 10,
                  top: -2,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Theme.of(context).colorScheme.surface,
                      border: Border.all(color: tokens.amal, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.star_rounded,
                      size: 12,
                      color: tokens.amal,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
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

class _AddAmalPillButton extends StatelessWidget {
  const _AddAmalPillButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(40),
        onTap: onPressed,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                tokens.amal,
                Color.lerp(tokens.amal, colorScheme.onSurface, 0.14) ??
                    tokens.amal,
              ],
            ),
            borderRadius: BorderRadius.circular(40),
            boxShadow: [
              BoxShadow(
                color: tokens.amal.withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: 14,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  color: colorScheme.onPrimary,
                  size: 18,
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Text(
                    label,
                    style: textTheme.titleMedium?.copyWith(
                      color: colorScheme.onPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colorScheme.onPrimary.withValues(alpha: 0.20),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.add_rounded,
                    color: colorScheme.onPrimary,
                    size: 18,
                  ),
                ),
              ],
            ),
          ),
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

          return _CategoryPill(
            label: isAll ? l10n.all : category!.name,
            icon: isAll
                ? Icons.grid_view_rounded
                : _iconForKey(category!.iconKey),
            selected: selected,
            onTap: () => onSelected(category?.id),
          );
        },
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    final bg = selected ? tokens.amal : colorScheme.surface;
    final fg = selected ? colorScheme.onPrimary : colorScheme.onSurface;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(40),
      elevation: selected ? 0 : 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(40),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(40),
            border: Border.all(
              color: selected ? Colors.transparent : tokens.outlineSubtle,
            ),
            boxShadow: [
              if (!selected)
                BoxShadow(
                  color: colorScheme.shadow.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
            ],
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 10,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: fg),
              const SizedBox(width: 6),
              Text(
                label,
                style: textTheme.labelLarge?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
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
          ],
        ),
      ),
    );
  }
}

class _DailyAmalEmptyState extends StatelessWidget {
  const _DailyAmalEmptyState({
    required this.onAddPressed,
    required this.onPresetPressed,
  });

  final VoidCallback onAddPressed;
  final VoidCallback onPresetPressed;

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
            _DailyAmalActionsRow(
              onAddPressed: onAddPressed,
              onPresetPressed: onPresetPressed,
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

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<String>(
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

class DailyAmalReminderSheet extends ConsumerStatefulWidget {
  const DailyAmalReminderSheet({
    required this.item,
    required this.reminder,
    super.key,
  });

  final TrackerItem item;
  final ReminderRule? reminder;

  @override
  ConsumerState<DailyAmalReminderSheet> createState() =>
      _DailyAmalReminderSheetState();
}

class _DailyAmalReminderSheetState
    extends ConsumerState<DailyAmalReminderSheet> {
  late TimeOfDay _selectedTime;
  final Set<int> _selectedDays = {};
  bool _saving = false;

  bool get _hasEnabledReminder => widget.reminder?.isEnabled ?? false;

  @override
  void initState() {
    super.initState();
    final reminder = widget.reminder;
    _selectedTime = reminder?.hour == null || reminder?.minute == null
        ? TimeOfDay.now()
        : TimeOfDay(hour: reminder!.hour!, minute: reminder.minute!);
    _selectedDays.addAll(decodeReminderDaysOfWeek(reminder?.daysOfWeek));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final tokens = context.tokens;
    final bottomPadding = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: tokens.amal.withValues(alpha: 0.12),
                  foregroundColor: tokens.amal,
                  child: const Icon(Icons.notifications_active_outlined),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _hasEnabledReminder
                            ? l10n.editReminder
                            : l10n.addReminder,
                        style: textTheme.titleLarge?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        widget.item.title,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule_rounded),
              title: Text(l10n.reminderTime),
              subtitle: Text(_selectedTime.format(context)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: _pickTime,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.repeatDays,
              style: textTheme.titleSmall?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                FilterChip(
                  label: Text(l10n.everyDay),
                  selected: _selectedDays.isEmpty,
                  onSelected: (_) {
                    setState(_selectedDays.clear);
                  },
                ),
                for (var day = DateTime.monday; day <= DateTime.sunday; day++)
                  FilterChip(
                    label: Text(_weekdayLabel(context, day)),
                    selected: _selectedDays.contains(day),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedDays.add(day);
                        } else {
                          _selectedDays.remove(day);
                        }
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_hasEnabledReminder) ...[
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : _disableReminder,
                  icon: const Icon(Icons.notifications_off_outlined),
                  label: Text(l10n.removeReminder),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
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
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _saveReminder,
                    icon: const Icon(Icons.notifications_active_outlined),
                    label: Text(l10n.save),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (selected != null) {
      setState(() => _selectedTime = selected);
    }
  }

  Future<void> _saveReminder() async {
    setState(() => _saving = true);

    final service = ref.read(reminderNotificationServiceProvider);
    final permissionGranted = await service.requestNotificationPermission();
    if (!mounted) {
      return;
    }
    if (!permissionGranted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).reminderBlocked)),
      );
      return;
    }

    final rule = await ref
        .read(reminderRepositoryProvider)
        .saveFixedTimeReminder(
          targetType: ReminderTargetType.trackerItem,
          targetId: widget.item.id,
          title: widget.item.title,
          hour: _selectedTime.hour,
          minute: _selectedTime.minute,
          daysOfWeek: _selectedDays.toList(growable: false),
        );
    await service.scheduleReminder(rule);

    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).reminderSaved)),
    );
    Navigator.of(context).pop();
  }

  Future<void> _disableReminder() async {
    setState(() => _saving = true);

    final reminder = widget.reminder;
    if (reminder != null) {
      await ref
          .read(reminderRepositoryProvider)
          .disableReminderForTarget(
            targetType: ReminderTargetType.trackerItem,
            targetId: widget.item.id,
          );
      await ref
          .read(reminderNotificationServiceProvider)
          .cancelReminder(reminder);
    }

    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).reminderRemoved)),
    );
    Navigator.of(context).pop();
  }
}

String _weekdayLabel(BuildContext context, int weekday) {
  final labels = MaterialLocalizations.of(context).narrowWeekdays;
  return labels[weekday % DateTime.daysPerWeek];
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
            Card(
              child: ListTile(
                leading: const Icon(Icons.auto_awesome_rounded),
                title: Text(pack.title),
                subtitle: Text(pack.description),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _applyPreset(context, ref, pack),
              ),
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
      items: const [
        _DailyAmalPresetItem(
          title: 'Use miswak',
          categoryName: 'Miswak',
          iconKey: 'checklist',
        ),
        _DailyAmalPresetItem(
          title: 'Read Surah Mulk',
          categoryName: 'Quran',
          iconKey: 'menu_book',
        ),
        _DailyAmalPresetItem(
          title: 'Make dua for parents',
          categoryName: 'Dua',
          iconKey: 'checklist',
        ),
      ],
    ),
    _DailyAmalPresetPack(
      title: l10n.presetSunnahRoutine,
      description: l10n.presetSunnahRoutineDescription,
      items: const [
        _DailyAmalPresetItem(
          title: 'Morning azkar',
          categoryName: 'Masnun Amal',
          iconKey: 'repeat',
        ),
        _DailyAmalPresetItem(
          title: 'Evening azkar',
          categoryName: 'Masnun Amal',
          iconKey: 'repeat',
        ),
        _DailyAmalPresetItem(
          title: 'Two rakah nafl',
          categoryName: 'Nafl Prayer',
          iconKey: 'checklist',
        ),
      ],
    ),
    _DailyAmalPresetPack(
      title: l10n.presetQuranStarter,
      description: l10n.presetQuranStarterDescription,
      items: const [
        _DailyAmalPresetItem(
          title: 'Read one page Quran',
          categoryName: 'Quran',
          iconKey: 'menu_book',
        ),
        _DailyAmalPresetItem(
          title: 'Review a short surah',
          categoryName: 'Quran',
          iconKey: 'menu_book',
        ),
        _DailyAmalPresetItem(
          title: 'Listen to Quran recitation',
          categoryName: 'Quran',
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

Future<void> _showManageCategoriesSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => const ManageDailyAmalCategoriesSheet(),
  );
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
