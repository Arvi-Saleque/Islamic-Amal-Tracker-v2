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

final selectedReadingDateProvider =
    NotifierProvider<_SelectedReadingDateController, DateTime>(
      _SelectedReadingDateController.new,
    );

class _SelectedReadingDateController extends Notifier<DateTime> {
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

final readingBootstrapProvider = FutureProvider<void>((ref) async {
  await ref.watch(databaseSeedProvider.future);
});

final readingItemsProvider = StreamProvider<List<TrackerItem>>((ref) {
  ref.watch(readingBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchItems(TrackerSection.reading);
});

final readingCategoriesProvider = StreamProvider<List<TrackerCategory>>((ref) {
  ref.watch(readingBootstrapProvider);
  return ref
      .watch(trackerRepositoryProvider)
      .watchCategories(TrackerSection.reading);
});

final readingLogsProvider = StreamProvider.family<List<ReadingLog>, DateTime>((
  ref,
  date,
) {
  ref.watch(readingBootstrapProvider);
  return ref.watch(trackerRepositoryProvider).watchReadingLogsForDate(date);
});

final readingReminderRulesProvider = StreamProvider<List<ReminderRule>>((ref) {
  ref.watch(readingBootstrapProvider);
  final items =
      ref.watch(readingItemsProvider).whenOrNull(data: (value) => value) ??
      const <TrackerItem>[];

  return ref
      .watch(reminderRepositoryProvider)
      .watchRulesForTargets(
        targetType: ReminderTargetType.trackerItem,
        targetIds: [for (final item in items) item.id],
      );
});

class ReadingScreen extends ConsumerWidget {
  const ReadingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedReadingDateProvider);
    final items = ref.watch(readingItemsProvider);
    final logs = ref.watch(readingLogsProvider(selectedDate));
    final categories = ref.watch(readingCategoriesProvider);
    final reminders = ref.watch(readingReminderRulesProvider);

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
            _ReadingHeader(onAddPressed: () => _showAddReadingSheet(context)),
            const SizedBox(height: AppSpacing.lg),
            _ReadingDateSwitcher(date: selectedDate),
            const SizedBox(height: AppSpacing.lg),
            items.when(
              data: (readingItems) => logs.when(
                data: (readingLogs) => categories.when(
                  data: (readingCategories) => _ReadingDashboard(
                    date: selectedDate,
                    items: readingItems,
                    logs: readingLogs,
                    categories: readingCategories,
                    reminders:
                        reminders.whenOrNull(data: (value) => value) ??
                        const <ReminderRule>[],
                    onAddPressed: () => _showAddReadingSheet(context),
                  ),
                  error: (error, _) =>
                      _ReadingErrorCard(message: error.toString()),
                  loading: () => const _ReadingLoadingCard(),
                ),
                error: (error, _) =>
                    _ReadingErrorCard(message: error.toString()),
                loading: () => const _ReadingLoadingCard(),
              ),
              error: (error, _) => _ReadingErrorCard(message: error.toString()),
              loading: () => const _ReadingLoadingCard(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReadingHeader extends StatelessWidget {
  const _ReadingHeader({required this.onAddPressed});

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
              Icons.auto_stories_rounded,
              size: 118,
              color: tokens.dua.withValues(alpha: 0.08),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tokens.dua.withValues(alpha: 0.12),
                  border: Border.all(color: tokens.dua.withValues(alpha: 0.35)),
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
                    Icons.menu_book_rounded,
                    color: tokens.dua,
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
                      l10n.reading,
                      style: textTheme.displaySmall?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.readingSubtitle,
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
                tooltip: l10n.addReading,
                onPressed: onAddPressed,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReadingDateSwitcher extends ConsumerWidget {
  const _ReadingDateSwitcher({required this.date});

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
              onPressed: () =>
                  ref.read(selectedReadingDateProvider.notifier).previousDay(),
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
                          .read(selectedReadingDateProvider.notifier)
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
                  ref.read(selectedReadingDateProvider.notifier).nextDay(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReadingDashboard extends StatelessWidget {
  const _ReadingDashboard({
    required this.date,
    required this.items,
    required this.logs,
    required this.categories,
    required this.reminders,
    required this.onAddPressed,
  });

  final DateTime date;
  final List<TrackerItem> items;
  final List<ReadingLog> logs;
  final List<TrackerCategory> categories;
  final List<ReminderRule> reminders;
  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    final logsByItemId = {for (final log in logs) log.trackerItemId: log};
    final remindersByItemId = {
      for (final reminder in reminders) reminder.targetId: reminder,
    };
    final totalCompleted = logs.fold<double>(
      0,
      (sum, log) => sum + log.completedValue,
    );
    final totalTarget = items.fold<double>(
      0,
      (sum, item) => sum + _targetFor(item, logsByItemId[item.id]),
    );
    final completedItems = items.where((item) {
      final target = _targetFor(item, logsByItemId[item.id]);
      final completed = logsByItemId[item.id]?.completedValue ?? 0;
      return target > 0 && completed >= target;
    }).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ReadingProgressCard(
          completedValue: totalCompleted,
          targetValue: totalTarget,
          completedItems: completedItems,
          totalItems: items.length,
        ),
        const SizedBox(height: AppSpacing.xl),
        if (items.isEmpty)
          _ReadingEmptyState(onAddPressed: onAddPressed)
        else ...[
          _ReadingListTitle(onAddPressed: onAddPressed),
          const SizedBox(height: AppSpacing.md),
          for (final item in items) ...[
            _ReadingItemCard(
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

class _ReadingProgressCard extends StatelessWidget {
  const _ReadingProgressCard({
    required this.completedValue,
    required this.targetValue,
    required this.completedItems,
    required this.totalItems,
  });

  final double completedValue;
  final double targetValue;
  final int completedItems;
  final int totalItems;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final progress = targetValue == 0
        ? 0.0
        : (completedValue / targetValue).clamp(0.0, 1.0);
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
                Icons.auto_stories_rounded,
                color: tokens.dua.withValues(alpha: 0.06),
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
                      color: tokens.dua,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        l10n.readingProgress,
                        style: textTheme.titleMedium?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Text(
                      '$percent%',
                      style: textTheme.headlineSmall?.copyWith(
                        color: tokens.dua,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  _numberText(completedValue),
                  style: textTheme.displaySmall?.copyWith(
                    color: tokens.dua,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.totalReadingToday,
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
                    color: tokens.dua,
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
                      color: tokens.dua,
                    ),
                    _MetricChip(
                      icon: Icons.flag_rounded,
                      label: l10n.targetValue,
                      value: targetValue == 0
                          ? l10n.noTarget
                          : _numberText(targetValue),
                      color: tokens.dua,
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

class _ReadingListTitle extends StatelessWidget {
  const _ReadingListTitle({required this.onAddPressed});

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
          l10n.readingList,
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
          icon: Icon(Icons.add_circle_rounded, color: tokens.dua),
          tooltip: l10n.addReading,
        ),
      ],
    );
  }
}

class _ReadingItemCard extends ConsumerWidget {
  const _ReadingItemCard({
    required this.date,
    required this.item,
    required this.log,
    required this.category,
    required this.reminder,
  });

  final DateTime date;
  final TrackerItem item;
  final ReadingLog? log;
  final TrackerCategory? category;
  final ReminderRule? reminder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final completed = log?.completedValue ?? 0;
    final target = _targetFor(item, log);
    final progress = target == 0 ? 0.0 : (completed / target).clamp(0.0, 1.0);
    final unit = _unitFromValue(log?.unit ?? item.unit);

    return Material(
      color: colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: () => _showReadingLogSheet(context, date, item, log),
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _RoundBadge(icon: Icons.menu_book_rounded, color: tokens.dua),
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
                              category?.name ?? l10n.reading,
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (item.reminderEnabled)
                              Icon(
                                Icons.notifications_active_outlined,
                                size: 16,
                                color: tokens.dua,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _ReadingItemMenu(item: item, reminder: reminder),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: LinearProgressIndicator(
                  minHeight: 8,
                  value: progress,
                  color: tokens.dua,
                  backgroundColor: tokens.outlineSubtle,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      target == 0
                          ? '${_numberText(completed)} ${unit.label(l10n)}'
                          : '${_numberText(completed)}/${_numberText(target)} ${unit.label(l10n)}',
                      style: textTheme.titleSmall?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () =>
                        _showReadingLogSheet(context, date, item, log),
                    icon: const Icon(Icons.edit_note_rounded),
                    label: Text(l10n.updateProgress),
                  ),
                ],
              ),
              if (log?.sourceName != null || log?.note != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  [
                    if (log?.sourceName != null) log!.sourceName!,
                    if (log?.note != null) log!.note!,
                  ].join(' - '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.3,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ReadingItemMenu extends StatelessWidget {
  const _ReadingItemMenu({required this.item, required this.reminder});

  final TrackerItem item;
  final ReminderRule? reminder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PopupMenuButton<_ReadingItemAction>(
      tooltip: '',
      onSelected: (action) async {
        switch (action) {
          case _ReadingItemAction.edit:
            await showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              builder: (context) => AddEditReadingSheet(item: item),
            );
          case _ReadingItemAction.reminder:
            await showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              builder: (context) => ReminderSheet(
                targetType: ReminderTargetType.trackerItem,
                targetId: item.id,
                title: item.title,
                accentColor: context.tokens.dua,
                icon: Icons.notifications_active_outlined,
                reminder: reminder,
              ),
            );
          case _ReadingItemAction.remove:
            final confirmed = await _showConfirmDialog(
              context: context,
              title: l10n.removeReadingTitle,
              message: l10n.removeReadingMessage(item.title),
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
        PopupMenuItem(value: _ReadingItemAction.edit, child: Text(l10n.edit)),
        PopupMenuItem(
          value: _ReadingItemAction.reminder,
          child: Text(l10n.reminder),
        ),
        PopupMenuItem(
          value: _ReadingItemAction.remove,
          child: Text(l10n.archive),
        ),
      ],
    );
  }
}

enum _ReadingItemAction { edit, reminder, remove }

class AddEditReadingSheet extends ConsumerStatefulWidget {
  const AddEditReadingSheet({super.key, this.item});

  final TrackerItem? item;

  @override
  ConsumerState<AddEditReadingSheet> createState() =>
      _AddEditReadingSheetState();
}

class _AddEditReadingSheetState extends ConsumerState<AddEditReadingSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _targetController = TextEditingController();
  String? _selectedCategoryId;
  ReadingUnit _unit = ReadingUnit.pages;
  bool _saving = false;

  bool get _isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item != null) {
      _titleController.text = item.title;
      _selectedCategoryId = item.categoryId;
      _unit = _unitFromValue(item.unit);
      if (item.targetValue != null) {
        _targetController.text = _numberText(item.targetValue!);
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
    final categories = ref.watch(readingCategoriesProvider);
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
                _isEditing ? l10n.editReading : l10n.addReading,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                controller: _titleController,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.readingPlanName,
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return l10n.readingPlanNameRequired;
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _targetController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                decoration: InputDecoration(
                  labelText: l10n.targetValue,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<ReadingUnit>(
                initialValue: _unit,
                decoration: InputDecoration(
                  labelText: l10n.readingUnit,
                  border: const OutlineInputBorder(),
                ),
                items: [
                  for (final unit in ReadingUnit.values)
                    DropdownMenuItem(
                      value: unit,
                      child: Text(unit.label(l10n)),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _unit = value);
                  }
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
                    _ReadingErrorCard(message: error.toString()),
                loading: () => const _ReadingLoadingCard(),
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
            .read(readingCategoriesProvider)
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
    final target = targetText.isEmpty ? null : double.tryParse(targetText);

    if (item == null) {
      await repository.createTrackerItem(
        section: TrackerSection.reading,
        categoryId: categoryId,
        title: _titleController.text.trim(),
        trackerType: TrackerType.readingProgress,
        targetValue: target,
        unit: _unit.value,
        iconKey: 'menu_book',
        colorToken: 'dua',
      );
    } else {
      await repository.updateTrackerItem(
        trackerItemId: item.id,
        categoryId: categoryId,
        title: _titleController.text.trim(),
        targetValue: target,
        unit: _unit.value,
        iconKey: item.iconKey,
        colorToken: item.colorToken,
      );
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }
}

class LogReadingSheet extends ConsumerStatefulWidget {
  const LogReadingSheet({
    required this.date,
    required this.item,
    required this.log,
    super.key,
  });

  final DateTime date;
  final TrackerItem item;
  final ReadingLog? log;

  @override
  ConsumerState<LogReadingSheet> createState() => _LogReadingSheetState();
}

class _LogReadingSheetState extends ConsumerState<LogReadingSheet> {
  final _formKey = GlobalKey<FormState>();
  final _completedController = TextEditingController();
  final _targetController = TextEditingController();
  final _sourceController = TextEditingController();
  final _startController = TextEditingController();
  final _endController = TextEditingController();
  final _durationController = TextEditingController();
  final _noteController = TextEditingController();
  late ReadingType _readingType;
  late ReadingUnit _unit;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final log = widget.log;
    _readingType = _readingTypeFromValue(log?.readingType);
    _unit = _unitFromValue(log?.unit ?? widget.item.unit);
    _completedController.text = _numberText(log?.completedValue ?? 0);
    final target = log?.targetValue ?? widget.item.targetValue;
    if (target != null) {
      _targetController.text = _numberText(target);
    }
    _sourceController.text = log?.sourceName ?? '';
    _startController.text = log?.startReference ?? '';
    _endController.text = log?.endReference ?? '';
    if (log?.durationMinutes != null) {
      _durationController.text = log!.durationMinutes.toString();
    }
    _noteController.text = log?.note ?? '';
  }

  @override
  void dispose() {
    _completedController.dispose();
    _targetController.dispose();
    _sourceController.dispose();
    _startController.dispose();
    _endController.dispose();
    _durationController.dispose();
    _noteController.dispose();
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
                l10n.logReading,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(widget.item.title),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _completedController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      decoration: InputDecoration(
                        labelText: l10n.completedValue,
                        border: const OutlineInputBorder(),
                      ),
                      validator: _requiredNumberValidator(context),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: TextFormField(
                      controller: _targetController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      decoration: InputDecoration(
                        labelText: l10n.targetValue,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<ReadingUnit>(
                initialValue: _unit,
                decoration: InputDecoration(
                  labelText: l10n.readingUnit,
                  border: const OutlineInputBorder(),
                ),
                items: [
                  for (final unit in ReadingUnit.values)
                    DropdownMenuItem(
                      value: unit,
                      child: Text(unit.label(l10n)),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _unit = value);
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<ReadingType>(
                initialValue: _readingType,
                decoration: InputDecoration(
                  labelText: l10n.readingType,
                  border: const OutlineInputBorder(),
                ),
                items: [
                  for (final type in ReadingType.values)
                    DropdownMenuItem(
                      value: type,
                      child: Text(type.label(l10n)),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _readingType = value);
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _sourceController,
                decoration: InputDecoration(
                  labelText: l10n.sourceName,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _startController,
                      decoration: InputDecoration(
                        labelText: l10n.startReference,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: TextFormField(
                      controller: _endController,
                      decoration: InputDecoration(
                        labelText: l10n.endReference,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _durationController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: l10n.durationMinutes,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _noteController,
                minLines: 2,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: l10n.readingNote,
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
      ),
    );
  }

  FormFieldValidator<String> _requiredNumberValidator(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return (value) {
      final parsed = double.tryParse(value?.trim() ?? '');
      if (parsed == null || parsed < 0) {
        return l10n.completedValueRequired;
      }
      return null;
    };
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _saving = true);

    final targetText = _targetController.text.trim();
    final durationText = _durationController.text.trim();

    await ref
        .read(trackerRepositoryProvider)
        .setReadingProgress(
          trackerItemId: widget.item.id,
          date: widget.date,
          readingType: _readingType,
          completedValue: double.parse(_completedController.text.trim()),
          targetValue: targetText.isEmpty ? null : double.tryParse(targetText),
          unit: _unit,
          sourceName: _sourceController.text,
          startReference: _startController.text,
          endReference: _endController.text,
          durationMinutes: durationText.isEmpty
              ? null
              : int.parse(durationText),
          note: _noteController.text,
        );

    if (mounted) {
      Navigator.of(context).pop();
    }
  }
}

class _ReadingEmptyState extends StatelessWidget {
  const _ReadingEmptyState({required this.onAddPressed});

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
            _RoundBadge(icon: Icons.menu_book_rounded, color: tokens.dua),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.noReadingItems,
              style: textTheme.titleLarge?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.addFirstReading,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: onAddPressed,
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.addReading),
            ),
          ],
        ),
      ),
    );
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
            child: Icon(icon, color: tokens.dua),
          ),
        ),
      ),
    );
  }
}

class _ReadingLoadingCard extends StatelessWidget {
  const _ReadingLoadingCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: CircularProgressIndicator(color: context.tokens.dua),
        ),
      ),
    );
  }
}

class _ReadingErrorCard extends StatelessWidget {
  const _ReadingErrorCard({required this.message});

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
    border: Border.all(color: tokens.dua.withValues(alpha: 0.35)),
    boxShadow: [
      BoxShadow(
        color: colorScheme.shadow.withValues(alpha: 0.08),
        blurRadius: 18,
        offset: const Offset(0, 6),
      ),
    ],
  );
}

Future<void> _showAddReadingSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => const AddEditReadingSheet(),
  );
}

Future<void> _showReadingLogSheet(
  BuildContext context,
  DateTime date,
  TrackerItem item,
  ReadingLog? log,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => LogReadingSheet(date: date, item: item, log: log),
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

double _targetFor(TrackerItem item, ReadingLog? log) {
  return log?.targetValue ?? item.targetValue ?? 0;
}

String _shortDate(DateTime date) {
  return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

String _longDate(BuildContext context, DateTime date) {
  return intl.DateFormat.yMMMMEEEEd(
    AppLocalizations.of(context).localeName,
  ).format(date);
}

String _numberText(double value) {
  if (value == value.roundToDouble()) {
    return value.round().toString();
  }
  return value.toStringAsFixed(1);
}

ReadingUnit _unitFromValue(String? value) {
  for (final unit in ReadingUnit.values) {
    if (unit.value == value) {
      return unit;
    }
  }
  return ReadingUnit.pages;
}

ReadingType _readingTypeFromValue(String? value) {
  for (final type in ReadingType.values) {
    if (type.value == value) {
      return type;
    }
  }
  return ReadingType.quran;
}

extension _ReadingUnitLabel on ReadingUnit {
  String label(AppLocalizations l10n) {
    return switch (this) {
      ReadingUnit.pages => l10n.pages,
      ReadingUnit.minutes => l10n.minutes,
      ReadingUnit.ayah => l10n.ayah,
      ReadingUnit.surah => l10n.surah,
      ReadingUnit.juz => l10n.juz,
      ReadingUnit.chapters => l10n.chapters,
      ReadingUnit.hadithCount => l10n.hadithCount,
      ReadingUnit.custom => l10n.custom,
    };
  }
}

extension _ReadingTypeLabel on ReadingType {
  String label(AppLocalizations l10n) {
    return switch (this) {
      ReadingType.quran => l10n.quran,
      ReadingType.hadith => l10n.hadith,
      ReadingType.tafsir => l10n.tafsir,
      ReadingType.seerah => l10n.seerah,
      ReadingType.islamicBook => l10n.islamicBook,
      ReadingType.custom => l10n.custom,
    };
  }
}
