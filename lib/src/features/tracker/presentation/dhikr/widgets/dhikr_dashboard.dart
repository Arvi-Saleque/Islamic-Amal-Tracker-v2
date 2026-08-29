import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/localization/generated/app_localizations.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../../../data/tracker_repository.dart';
import '../providers/selected_dhikr_item_controller.dart';
import '../utils/dhikr_l10n_helper.dart';
import 'dhikr_helpers.dart';
import 'dhikr_item_card.dart';
import 'dhikr_list_title.dart';
import 'dhikr_total_summary_card.dart';
import 'dhikr_tasbih_counter.dart';
import 'dhikr_milestone_row.dart';
import 'dhikr_selector_carousel.dart';
import '../../dhikr_showcase.dart';
import '../providers/dhikr_daily_progress_provider.dart';

class DhikrDashboard extends ConsumerWidget {
  const DhikrDashboard({
    required this.date,
    required this.categories,
    required this.progress,
    required this.reminders,
    super.key,
  });

  final DateTime date;
  final DhikrDailyProgress progress;
  final List<TrackerCategory> categories;
  final List<ReminderRule> reminders;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final selectedItemId = ref.watch(selectedDhikrItemIdProvider);
    final items = progress.items;
    final logsByItemId = progress.logsByItemId;
    final remindersByItemId = {
      for (final reminder in reminders) reminder.targetId: reminder,
    };
    final effectiveItem = effectiveSelectedDhikrItem(items, selectedItemId);

    final tokens = context.tokens;

    int? morningIdx;
    int? eveningIdx;
    int? istighfarIdx;
    int? duroodIdx;

    for (var idx = 0; idx < items.length; idx++) {
      final title = items[idx].title.toLowerCase();
      final meta = items[idx].metadataJson ?? '';

      if (morningIdx == null &&
          (meta.contains('morning_dhikr') || title.contains('morning'))) {
        morningIdx = idx;
      } else if (eveningIdx == null &&
          (meta.contains('evening_dhikr') || title.contains('evening'))) {
        eveningIdx = idx;
      } else if (istighfarIdx == null &&
          (meta.contains('istighfar') ||
              title.contains('istighfar') ||
              title.contains('ইস্তিগফার'))) {
        istighfarIdx = idx;
      } else if (duroodIdx == null &&
          (meta.contains('durood') ||
              title.contains('durood') ||
              title.contains('দরূদ') ||
              title.contains('দুরুদ'))) {
        duroodIdx = idx;
      }
    }

    // Fallbacks to avoid breaking showcase
    morningIdx ??= items.isNotEmpty ? 0 : null;
    eveningIdx ??= items.length > 1 ? 1 : null;
    istighfarIdx ??= items.length > 2 ? 2 : null;
    duroodIdx ??= items.length > 3 ? 3 : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DhikrShowcase.buildProgressTarget(
          context,
          hasItems: items.isNotEmpty,
          child: DhikrTotalSummaryCard(
            rawCompletedCount: progress.rawCompletedCount,
            creditedCompletedCount: progress.creditedCompletedCount,
            completedItems: progress.completedItems,
            totalItems: progress.totalItems,
            targetCount: progress.totalTarget,
            date: date,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),

        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: PremiumEmptyState(
              icon: Icons.mosque_rounded,
              title: l10n.startFirstRemembrance,
              body: l10n.addDhikrTargetBegin,
              accentColor: tokens.dhikrAccent,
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
            DhikrShowcase.buildTasbihTarget(
              context,
              hasItems: items.isNotEmpty,
              child: DhikrTasbihCounter(
                key: ValueKey('${effectiveItem.id}-${shortDhikrDate(date)}'),
                title: DhikrL10nHelper.localizeItemTitle(
                  context,
                  effectiveItem.title,
                ),
                subtitle:
                    findDhikrCategory(
                          categories,
                          effectiveItem.categoryId,
                        )?.name !=
                        null
                    ? DhikrL10nHelper.localizeCategoryName(
                        context,
                        findDhikrCategory(
                          categories,
                          effectiveItem.categoryId,
                        )!.name,
                      )
                    : null,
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
                onCustomAmount: (amount) => _addCount(
                  ref,
                  effectiveItem,
                  logsByItemId[effectiveItem.id],
                  amount,
                ),
                onReset: () => _resetCount(
                  ref,
                  effectiveItem,
                  logsByItemId[effectiveItem.id],
                ),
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

          const DhikrListTitle(),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < items.length; i++) ...[
            _buildShowcaseDhikrItem(
              context,
              ref,
              i,
              items[i],
              logsByItemId[items[i].id],
              findDhikrCategory(categories, items[i].categoryId),
              remindersByItemId[items[i].id],
              items[i].id == effectiveItem?.id,
              items.isNotEmpty,
              morningIdx: morningIdx,
              eveningIdx: eveningIdx,
              istighfarIdx: istighfarIdx,
              duroodIdx: duroodIdx,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ],
    );
  }

  Widget _buildShowcaseDhikrItem(
    BuildContext context,
    WidgetRef ref,
    int i,
    TrackerItem item,
    DhikrLog? log,
    TrackerCategory? category,
    ReminderRule? reminder,
    bool selected,
    bool hasItems, {
    required int? morningIdx,
    required int? eveningIdx,
    required int? istighfarIdx,
    required int? duroodIdx,
  }) {
    final itemWidget = DhikrItemCard(
      key: ValueKey('${item.id}-${shortDhikrDate(date)}'),
      date: date,
      item: item,
      log: log,
      category: category,
      reminder: reminder,
      selected: selected,
      onSelected: () =>
          ref.read(selectedDhikrItemIdProvider.notifier).select(item.id),
      onIncrement: (amount) => _addCount(ref, item, log, amount),
    );

    if (i == morningIdx) {
      return DhikrShowcase.buildPresetDhikrsTarget(
        context,
        hasItems: hasItems,
        child: itemWidget,
      );
    } else if (i == eveningIdx) {
      return DhikrShowcase.buildSilentRemindersTarget(
        context,
        hasItems: hasItems,
        child: itemWidget,
      );
    } else if (i == istighfarIdx) {
      return DhikrShowcase.buildInitialProgressTarget(
        context,
        hasItems: hasItems,
        child: itemWidget,
      );
    } else if (i == duroodIdx) {
      return DhikrShowcase.buildRoutineLinkedTarget(
        context,
        hasItems: hasItems,
        child: itemWidget,
      );
    }
    return itemWidget;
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
