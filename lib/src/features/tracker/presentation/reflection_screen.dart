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

final selectedReflectionDateProvider =
    NotifierProvider<_SelectedReflectionDateController, DateTime>(
      _SelectedReflectionDateController.new,
    );

class _SelectedReflectionDateController extends Notifier<DateTime> {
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

final reflectionBootstrapProvider = FutureProvider<void>((ref) async {
  await ref.watch(databaseSeedProvider.future);
});

final reflectionItemsProvider = StreamProvider<List<TrackerItem>>((ref) {
  ref.watch(reflectionBootstrapProvider);
  return ref.watch(trackerRepositoryProvider).watchItems(TrackerSection.gunah);
});

final reflectionCategoriesProvider = StreamProvider<List<TrackerCategory>>((
  ref,
) {
  ref.watch(reflectionBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchCategories(TrackerSection.gunah);
});

final reflectionLogsProvider = StreamProvider.family<List<GunahLog>, DateTime>((
  ref,
  date,
) {
  ref.watch(reflectionBootstrapProvider);
  return ref.watch(trackerRepositoryProvider).watchGunahLogsForDate(date);
});

final reflectionReminderRulesProvider = StreamProvider<List<ReminderRule>>((
  ref,
) {
  ref.watch(reflectionBootstrapProvider);
  final items =
      ref.watch(reflectionItemsProvider).whenOrNull(data: (value) => value) ??
      const <TrackerItem>[];

  return ref
      .watch(reminderRepositoryProvider)
      .watchRulesForTargets(
        targetType: ReminderTargetType.trackerItem,
        targetIds: [for (final item in items) item.id],
      );
});

class ReflectionScreen extends ConsumerWidget {
  const ReflectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedReflectionDateProvider);
    final items = ref.watch(reflectionItemsProvider);
    final logs = ref.watch(reflectionLogsProvider(selectedDate));
    final categories = ref.watch(reflectionCategoriesProvider);
    final reminders = ref.watch(reflectionReminderRulesProvider);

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
            _ReflectionHeader(
              onAddPressed: () => _showAddReflectionSheet(context),
            ),
            const SizedBox(height: AppSpacing.lg),
            _ReflectionDateSwitcher(date: selectedDate),
            const SizedBox(height: AppSpacing.lg),
            items.when(
              data: (reflectionItems) => logs.when(
                data: (reflectionLogs) => categories.when(
                  data: (reflectionCategories) => _ReflectionDashboard(
                    date: selectedDate,
                    items: reflectionItems,
                    logs: reflectionLogs,
                    categories: reflectionCategories,
                    reminders:
                        reminders.whenOrNull(data: (value) => value) ??
                        const <ReminderRule>[],
                    onAddPressed: () => _showAddReflectionSheet(context),
                  ),
                  error: (error, _) =>
                      _ReflectionErrorCard(message: error.toString()),
                  loading: () => const _ReflectionLoadingCard(),
                ),
                error: (error, _) =>
                    _ReflectionErrorCard(message: error.toString()),
                loading: () => const _ReflectionLoadingCard(),
              ),
              error: (error, _) =>
                  _ReflectionErrorCard(message: error.toString()),
              loading: () => const _ReflectionLoadingCard(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReflectionHeader extends StatelessWidget {
  const _ReflectionHeader({required this.onAddPressed});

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
              Icons.lock_outline_rounded,
              size: 118,
              color: tokens.warning.withValues(alpha: 0.08),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tokens.warning.withValues(alpha: 0.12),
                  border: Border.all(
                    color: tokens.warning.withValues(alpha: 0.35),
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
                    Icons.shield_outlined,
                    color: tokens.warning,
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
                      l10n.reflection,
                      style: textTheme.displaySmall?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.reflectionSubtitle,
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
                tooltip: l10n.addReflection,
                onPressed: onAddPressed,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReflectionDateSwitcher extends ConsumerWidget {
  const _ReflectionDateSwitcher({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final isToday = AppDateUtils.isSameDate(date, DateTime.now());

    return DecoratedBox(
      decoration: _panelDecoration(context),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: [
            _SquareIconButton(
              icon: Icons.chevron_left_rounded,
              tooltip: l10n.previousDay,
              onPressed: () => ref
                  .read(selectedReflectionDateProvider.notifier)
                  .previousDay(),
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
                      onPressed: () => ref
                          .read(selectedReflectionDateProvider.notifier)
                          .today(),
                      child: Text(l10n.goToToday),
                    ),
                ],
              ),
            ),
            _SquareIconButton(
              icon: Icons.chevron_right_rounded,
              tooltip: l10n.nextDay,
              onPressed: () =>
                  ref.read(selectedReflectionDateProvider.notifier).nextDay(),
            ),
          ],
        ),
      ),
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
        _ReflectionProgressCard(
          supportiveCount: supportiveCount,
          totalItems: items.length,
        ),
        const SizedBox(height: AppSpacing.xl),
        if (items.isEmpty)
          _ReflectionEmptyState(onAddPressed: onAddPressed)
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

class _ReflectionProgressCard extends StatelessWidget {
  const _ReflectionProgressCard({
    required this.supportiveCount,
    required this.totalItems,
  });

  final int supportiveCount;
  final int totalItems;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final progress = totalItems == 0
        ? 0.0
        : (supportiveCount / totalItems).clamp(0.0, 1.0);
    final percent = (progress * 100).round();

    return DecoratedBox(
      decoration: _panelDecoration(context),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Stack(
          children: [
            PositionedDirectional(
              top: -20,
              end: -10,
              child: Icon(
                Icons.shield_outlined,
                color: tokens.warning.withValues(alpha: 0.06),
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
                      color: tokens.warning,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        l10n.reflectionProgress,
                        style: textTheme.titleMedium?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Text(
                      '$percent%',
                      style: textTheme.headlineSmall?.copyWith(
                        color: tokens.warning,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  '$supportiveCount/$totalItems',
                  style: textTheme.displaySmall?.copyWith(
                    color: tokens.warning,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.supportiveReflectionToday,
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
                    color: tokens.warning,
                    backgroundColor: tokens.outlineSubtle,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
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
          icon: Icon(Icons.add_circle_rounded, color: tokens.warning),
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

    return Material(
      color: colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: () => _showReflectionLogSheet(context, date, item, log),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: tokens.outlineSubtle),
            boxShadow: [
              BoxShadow(
                color: colorScheme.shadow.withValues(alpha: 0.06),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              _RoundBadge(icon: Icons.shield_outlined, color: tokens.warning),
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
                            size: 16,
                            color: tokens.warning,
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
        ),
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
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: status == GunahStatus.notMarked
            ? tokens.surfaceMuted
            : tokens.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: tokens.outlineSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Text(
          status.label(l10n),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: status == GunahStatus.notMarked
                ? colorScheme.onSurfaceVariant
                : tokens.warning,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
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
            await showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              builder: (context) => ReminderSheet(
                targetType: ReminderTargetType.trackerItem,
                targetId: item.id,
                title: item.title,
                accentColor: context.tokens.warning,
                icon: Icons.notifications_active_outlined,
                reminder: reminder,
              ),
            );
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
          value: _ReflectionItemAction.remove,
          child: Text(l10n.archive),
        ),
      ],
    );
  }
}

enum _ReflectionItemAction { edit, reminder, remove }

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
              TextFormField(
                controller: _titleController,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.reflectionName,
                  border: const OutlineInputBorder(),
                ),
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
                error: (error, _) =>
                    _ReflectionErrorCard(message: error.toString()),
                loading: () => const _ReflectionLoadingCard(),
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
                height: 1.35,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            DropdownButtonFormField<GunahStatus>(
              initialValue: _status,
              decoration: InputDecoration(
                labelText: l10n.reflectionStatus,
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final status in GunahStatus.values)
                  DropdownMenuItem(
                    value: status,
                    child: Text(status.label(l10n)),
                  ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _status = value);
                }
              },
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _resistanceController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: l10n.resistanceCount,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _noteController,
              minLines: 3,
              maxLines: 5,
              decoration: InputDecoration(
                labelText: l10n.privateNote,
                border: const OutlineInputBorder(),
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

class _ReflectionEmptyState extends StatelessWidget {
  const _ReflectionEmptyState({required this.onAddPressed});

  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return DecoratedBox(
      decoration: _panelDecoration(context),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _RoundBadge(icon: Icons.shield_outlined, color: tokens.warning),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.noReflectionItems,
              style: textTheme.titleLarge?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.addFirstReflection,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: onAddPressed,
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.addReflection),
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
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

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
            child: Icon(icon, color: tokens.warning),
          ),
        ),
      ),
    );
  }
}

class _ReflectionLoadingCard extends StatelessWidget {
  const _ReflectionLoadingCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: CircularProgressIndicator(color: context.tokens.warning),
        ),
      ),
    );
  }
}

class _ReflectionErrorCard extends StatelessWidget {
  const _ReflectionErrorCard({required this.message});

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

BoxDecoration _panelDecoration(BuildContext context) {
  final colorScheme = Theme.of(context).colorScheme;
  final tokens = context.tokens;

  return BoxDecoration(
    color: colorScheme.surface,
    borderRadius: BorderRadius.circular(AppRadius.md),
    border: Border.all(color: tokens.warning.withValues(alpha: 0.35)),
    boxShadow: [
      BoxShadow(
        color: colorScheme.shadow.withValues(alpha: 0.08),
        blurRadius: 18,
        offset: const Offset(0, 6),
      ),
    ],
  );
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
