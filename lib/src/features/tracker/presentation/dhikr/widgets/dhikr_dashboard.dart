import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../../../data/tracker_repository.dart';
import '../providers/selected_dhikr_item_controller.dart';
import 'dhikr_helpers.dart';
import 'dhikr_item_card.dart';
import 'dhikr_list_title.dart';
import 'dhikr_total_summary_card.dart';
import 'dhikr_tasbih_counter.dart';
import 'dhikr_milestone_row.dart';
import 'dhikr_selector_carousel.dart';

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

    final tokens = context.tokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DhikrTotalSummaryCard(
          completedCount: totalCompleted,
          completedItems: completedItems,
          totalItems: items.length,
          targetCount: totalTarget,
        ),
        const SizedBox(height: AppSpacing.xl),

        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: PremiumEmptyState(
              icon: Icons.mosque_rounded,
              title: 'Start your first remembrance',
              body: 'Add a Dhikr target and begin with a calm heart.',
              accentColor: tokens.dhikrAccent,
              action: FilledButton.icon(
                onPressed: onAddPressed,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add First Dhikr'),
              ),
            ),
          )
        else ...[
          // Carousel selector (takes full width, unpadded internally)
          Transform.translate(
            offset: const Offset(
              -AppSpacing.lg,
              0,
            ), // Adjust if layout adds padding
            child: SizedBox(
              width: MediaQuery.sizeOf(context).width,
              child: DhikrSelectorCarousel(
                items: items,
                logsByItemId: logsByItemId,
                categories: categories,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),

          if (effectiveItem != null) ...[
            DhikrTasbihCounter(
              title: effectiveItem.title,
              subtitle: findDhikrCategory(
                categories,
                effectiveItem.categoryId,
              )?.name,
              completed: logsByItemId[effectiveItem.id]?.completedCount ?? 0,
              target: dhikrTargetFor(
                effectiveItem,
                logsByItemId[effectiveItem.id],
              ),
              onAdd: () => _addCount(
                ref,
                effectiveItem,
                logsByItemId[effectiveItem.id],
                1,
              ),
              onMinus: () => _addCount(
                ref,
                effectiveItem,
                logsByItemId[effectiveItem.id],
                -1,
              ),
              onPlusTen: () => _addCount(
                ref,
                effectiveItem,
                logsByItemId[effectiveItem.id],
                10,
              ),
              onReset: () => _resetCount(
                ref,
                effectiveItem,
                logsByItemId[effectiveItem.id],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            DhikrMilestoneRow(
              completed: logsByItemId[effectiveItem.id]?.completedCount ?? 0,
              target: dhikrTargetFor(
                effectiveItem,
                logsByItemId[effectiveItem.id],
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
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

  Future<void> _addCount(
    WidgetRef ref,
    TrackerItem item,
    DhikrLog? log,
    int amount,
  ) {
    final target = dhikrTargetFor(item, log);
    return ref
        .read(trackerRepositoryProvider)
        .addDhikrCount(
          trackerItemId: item.id,
          date: date,
          amount: amount,
          targetCount: target == 0 ? null : target,
        );
  }

  Future<void> _resetCount(WidgetRef ref, TrackerItem item, DhikrLog? log) {
    final target = dhikrTargetFor(item, log);
    return ref
        .read(trackerRepositoryProvider)
        .setDhikrCount(
          trackerItemId: item.id,
          date: date,
          completedCount: 0,
          targetCount: target == 0 ? null : target,
        );
  }
}
