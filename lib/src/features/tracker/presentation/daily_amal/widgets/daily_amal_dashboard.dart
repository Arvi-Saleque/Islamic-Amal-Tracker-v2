import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../../../../reminders/presentation/reminder_sheet.dart';
import '../../../data/tracker_repository.dart';
import '../providers/selected_daily_amal_category_controller.dart';
import '../sheets/add_daily_amal_sheet.dart';
import '../sheets/daily_amal_preset_sheet.dart';
import 'category_filter_chips.dart';
import 'daily_amal_actions_row.dart';
import 'no_items_in_category_card.dart';
import 'timeline_amal_item.dart';

class DailyAmalDashboard extends ConsumerWidget {
  const DailyAmalDashboard({
    required this.categories,
    required this.items,
    required this.logs,
    required this.reminders,
    required this.onAddPressed,
    super.key,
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
          CategoryFilterChips(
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
            action: DailyAmalActionsRow(
              onAddPressed: onAddPressed,
              onPresetPressed: () => showDailyAmalPresetSheet(
                context: context,
                categories: categories,
                existingItems: items,
              ),
            ),
          )
        else if (visibleItems.isEmpty)
          const NoItemsInCategoryCard()
        else
          for (var i = 0; i < visibleItems.length; i++)
            TimelineAmalItem(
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

int _completedCount(
  List<TrackerItem> items,
  Map<String, DailyAmalLog> logsByItemId,
) {
  return items
      .where((item) => logsByItemId[item.id]?.isCompleted ?? false)
      .length;
}

TrackerCategory? _findCategory(List<TrackerCategory> categories, String id) {
  for (final category in categories) {
    if (category.id == id) {
      return category;
    }
  }
  return null;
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
