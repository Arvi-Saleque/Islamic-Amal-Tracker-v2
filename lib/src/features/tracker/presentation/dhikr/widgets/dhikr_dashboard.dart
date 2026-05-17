import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../providers/selected_dhikr_item_controller.dart';
import 'dhikr_counter_panel.dart';
import 'dhikr_helpers.dart';
import 'dhikr_item_card.dart';
import 'dhikr_list_title.dart';

class DhikrDashboard extends ConsumerWidget {
  const DhikrDashboard({
    required this.date,
    required this.items,
    required this.logs,
    required this.categories,
    required this.reminders,
    required this.onAddPressed,
    super.key,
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
    final effectiveItem = effectiveSelectedDhikrItem(items, selectedItemId);
    final totalCompleted = logs.fold<int>(
      0,
      (sum, log) => sum + log.completedCount,
    );
    final totalTarget = items.fold<int>(
      0,
      (sum, item) => sum + dhikrTargetFor(item, logsByItemId[item.id]),
    );
    final completedItems = items.where((item) {
      final target = dhikrTargetFor(item, logsByItemId[item.id]);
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
            DhikrCounterPanel(
              date: date,
              item: effectiveItem,
              log: logsByItemId[effectiveItem.id],
              category: findDhikrCategory(categories, effectiveItem.categoryId),
              reminder: remindersByItemId[effectiveItem.id],
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
          DhikrListTitle(onAddPressed: onAddPressed),
          const SizedBox(height: AppSpacing.md),
          for (final item in items) ...[
            DhikrItemCard(
              date: date,
              item: item,
              log: logsByItemId[item.id],
              category: findDhikrCategory(categories, item.categoryId),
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
