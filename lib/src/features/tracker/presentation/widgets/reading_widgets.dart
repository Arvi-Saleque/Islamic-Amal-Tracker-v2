part of '../reading_screen.dart';

class _ReadingDateSwitcher extends ConsumerWidget {
  const _ReadingDateSwitcher({required this.date});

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
          ref.read(selectedReadingDateProvider.notifier).previousDay(),
      onNext: () => ref.read(selectedReadingDateProvider.notifier).nextDay(),
      showTodayButton: !isToday,
      todayLabel: l10n.goToToday,
      onToday: () => ref.read(selectedReadingDateProvider.notifier).today(),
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
    final l10n = AppLocalizations.of(context);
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
        _buildReadingProgressCard(
          context,
          completedValue: totalCompleted,
          targetValue: totalTarget,
          completedItems: completedItems,
          totalItems: items.length,
        ),
        const SizedBox(height: AppSpacing.xl),
        if (items.isEmpty)
          PremiumEmptyState(
            icon: Icons.menu_book_rounded,
            title: l10n.noReadingItems,
            body: l10n.addFirstReading,
            accentColor: context.tokens.readingAccent,
            action: FilledButton.icon(
              onPressed: onAddPressed,
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.addReading),
            ),
          )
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

Widget _buildReadingProgressCard(
  BuildContext context, {
  required double completedValue,
  required double targetValue,
  required int completedItems,
  required int totalItems,
}) {
  final l10n = AppLocalizations.of(context);
  final tokens = context.tokens;
  final progress = targetValue == 0
      ? 0.0
      : (completedValue / targetValue).clamp(0.0, 1.0);
  final percent = (progress * 100).round();

  return PremiumProgressCard(
    title: l10n.readingProgress,
    subtitle: l10n.totalReadingToday,
    progress: progress,
    icon: Icons.auto_graph_rounded,
    accent: tokens.readingAccent,
    valueLabel: '$percent%',
    heroValue: _numberText(completedValue),
    heroLabel: l10n.totalReadingToday,
    backgroundIcon: Icons.auto_stories_rounded,
    metrics: [
      PremiumMetricChip(
        icon: Icons.check_circle_outline_rounded,
        label: l10n.completed,
        value: '$completedItems/$totalItems',
        accent: tokens.readingAccent,
      ),
      PremiumMetricChip(
        icon: Icons.flag_rounded,
        label: l10n.targetValue,
        value: targetValue == 0 ? l10n.noTarget : _numberText(targetValue),
        accent: tokens.readingAccent,
      ),
    ],
  );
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
          icon: Icon(Icons.add_circle_rounded, color: tokens.readingAccent),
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

    return PremiumCard(
      onTap: () => _showReadingLogSheet(context, date, item, log),
      padding: const EdgeInsets.all(AppSpacing.md),
      glow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PremiumRoundBadge(
                icon: Icons.menu_book_rounded,
                color: tokens.readingAccent,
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
                          category?.name ?? l10n.reading,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (item.reminderEnabled)
                          Icon(
                            Icons.notifications_active_outlined,
                            size: AppIconSizes.sm,
                            color: tokens.readingAccent,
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
          PremiumProgressBar(
            progress: progress,
            color: tokens.progressFill,
            height: 8,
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
                onPressed: () => _showReadingLogSheet(context, date, item, log),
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
            await showDialog<void>(
              context: context,
              barrierDismissible: true,
              builder: (context) => ReminderSheet(
                targetType: ReminderTargetType.trackerItem,
                targetId: item.id,
                title: item.title,
                accentColor: context.tokens.readingAccent,
                icon: Icons.notifications_active_outlined,
                reminder: reminder,
              ),
            );
          case _ReadingItemAction.routine:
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
          value: _ReadingItemAction.routine,
          child: Text(l10n.assignToRoutine),
        ),
        PopupMenuItem(
          value: _ReadingItemAction.remove,
          child: Text(l10n.archive),
        ),
      ],
    );
  }
}

enum _ReadingItemAction { edit, reminder, routine, remove }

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
