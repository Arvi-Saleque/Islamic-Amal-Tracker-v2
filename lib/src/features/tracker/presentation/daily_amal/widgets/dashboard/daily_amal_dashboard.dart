import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/database/app_database.dart';
import '../../../../../../core/database/database_enums.dart';
import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';
import '../../../../../reminders/presentation/reminder_sheet.dart';
import '../../../../data/tracker_repository.dart';
import '../../../controllers/tracker_archive_controller.dart';
import '../../providers/selected_daily_amal_category_controller.dart';
import '../../sheets/add_item/add_daily_amal_sheet.dart';
import '../../utils/daily_amal_l10n_helper.dart';
import '../../../../../routines/presentation/sheets/routine_slot_picker_dialog.dart';
import '../category_filter_chips.dart';
import '../no_items_in_category_card.dart';
import '../timeline/timeline_amal_item.dart';
import 'daily_amal_progress_summary.dart';
import '../../../amal_showcase.dart';
import '../../providers/amal_daily_progress_provider.dart';

class DailyAmalDashboard extends ConsumerWidget {
  const DailyAmalDashboard({
    required this.selectedDate,
    required this.categories,
    required this.progress,
    required this.reminders,
    super.key,
  });

  final DateTime selectedDate;
  final List<TrackerCategory> categories;
  final AmalDailyProgress progress;
  final List<ReminderRule> reminders;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final selectedCategoryId = ref.watch(selectedDailyAmalCategoryProvider);
    final items = progress.items;
    final logsByItemId = progress.logsByItemId;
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
    final totalCompleted = progress.completed;
    final total = progress.total;

    int? miswakIdx;
    int? mulkIdx;
    int? parentsIdx;
    int? naflIdx;

    for (var idx = 0; idx < visibleItems.length; idx++) {
      final title = visibleItems[idx].title.toLowerCase();
      final meta = visibleItems[idx].metadataJson ?? '';

      if (miswakIdx == null &&
          (meta.contains('balanced_miswak') || title.contains('miswak'))) {
        miswakIdx = idx;
      } else if (mulkIdx == null &&
          (meta.contains('balanced_surah_mulk') || title.contains('mulk'))) {
        mulkIdx = idx;
      } else if (parentsIdx == null &&
          (meta.contains('balanced_dua_parents') ||
              title.contains('parents') ||
              title.contains('parent') ||
              title.contains('মা-বাবা'))) {
        parentsIdx = idx;
      } else if (naflIdx == null &&
          (meta.contains('balanced_two_rakah_nafl') ||
              title.contains('nafl') ||
              title.contains('নফল'))) {
        naflIdx = idx;
      }
    }

    // Fallbacks if not found to avoid breaking showcase
    miswakIdx ??= visibleItems.isNotEmpty ? 0 : null;
    mulkIdx ??= visibleItems.length > 1 ? 1 : null;
    parentsIdx ??= visibleItems.length > 2 ? 2 : null;
    naflIdx ??= visibleItems.length > 3 ? 3 : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (categoriesWithItems.isNotEmpty) ...[
          AmalShowcase.buildCategoryTarget(
            context,
            hasCategories: true, // it is strictly true here
            child: CategoryFilterChips(
              categories: categoriesWithItems,
              selectedCategoryId: effectiveSelectedCategoryId,
              onSelected: (categoryId) {
                ref
                    .read(selectedDailyAmalCategoryProvider.notifier)
                    .select(categoryId);
              },
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        AmalShowcase.buildProgressTarget(
          context,
          hasCategories: categoriesWithItems.isNotEmpty,
          child: DailyAmalProgressSummary(
            completed: totalCompleted,
            total: total,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        if (items.isEmpty)
          PremiumEmptyState(
            icon: Icons.checklist_outlined,
            title: l10n.noDailyAmalItems,
            body: l10n.addFirstAmal,
            accentColor: tokens.amal,
          )
        else if (visibleItems.isEmpty)
          const NoItemsInCategoryCard()
        else ...[
          for (var i = 0; i < visibleItems.length; i++)
            _buildShowcaseItem(
              context,
              ref,
              i,
              visibleItems,
              categories,
              logsByItemId,
              remindersByItemId,
              categoriesWithItems,
              selectedDate,
              miswakIdx: miswakIdx,
              mulkIdx: mulkIdx,
              parentsIdx: parentsIdx,
              naflIdx: naflIdx,
            ),
        ],
      ],
    );
  }

  Widget _buildShowcaseItem(
    BuildContext context,
    WidgetRef ref,
    int i,
    List<TrackerItem> visibleItems,
    List<TrackerCategory> categories,
    Map<String, DailyAmalLog> logsByItemId,
    Map<String, ReminderRule> remindersByItemId,
    List<TrackerCategory> categoriesWithItems,
    DateTime selectedDate, {
    required int? miswakIdx,
    required int? mulkIdx,
    required int? parentsIdx,
    required int? naflIdx,
  }) {
    final itemWidget = TimelineAmalItem(
      key: ValueKey(visibleItems[i].id),
      item: visibleItems[i],
      category: _findCategory(categories, visibleItems[i].categoryId),
      isCompleted: logsByItemId[visibleItems[i].id]?.isCompleted ?? false,
      isFirst: i == 0,
      isLast: i == visibleItems.length - 1,
      index: i,
      onEdit: () => _showEditItemSheet(context, visibleItems[i]),
      onReminder: () => _showReminderSheet(
        context,
        visibleItems[i],
        remindersByItemId[visibleItems[i].id],
      ),
      onAssignToRoutine: () =>
          _showAssignToRoutineSheet(context, ref, visibleItems[i]),
      onRemove: () => _confirmRemoveItem(context, ref, visibleItems[i]),
      onChanged: (value) async {
        try {
          await ref
              .read(trackerRepositoryProvider)
              .setDailyAmalCompletion(
                trackerItemId: visibleItems[i].id,
                date: selectedDate,
                isCompleted: value,
              );
        } catch (error) {
          if (context.mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(error.toString())));
          }
        }
      },
    );

    final hasCats = categoriesWithItems.isNotEmpty;
    if (i == miswakIdx) {
      return AmalShowcase.buildPresetAmalsTarget(
        context,
        hasCategories: hasCats,
        child: itemWidget,
      );
    } else if (i == mulkIdx) {
      return AmalShowcase.buildSilentRemindersTarget(
        context,
        hasCategories: hasCats,
        child: itemWidget,
      );
    } else if (i == parentsIdx) {
      return AmalShowcase.buildInitialProgressTarget(
        context,
        hasCategories: hasCats,
        child: itemWidget,
      );
    } else if (i == naflIdx) {
      return AmalShowcase.buildRoutineLinkedTarget(
        context,
        hasCategories: hasCats,
        child: itemWidget,
      );
    }
    return itemWidget;
  }

  Future<void> _showEditItemSheet(BuildContext context, TrackerItem item) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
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
        title: DailyAmalL10nHelper.localizeItemTitle(context, item.title),
        accentColor: context.tokens.amal,
        icon: Icons.notifications_active_outlined,
        reminder: reminder,
      ),
    );
  }

  Future<void> _showAssignToRoutineSheet(
    BuildContext context,
    WidgetRef ref,
    TrackerItem item,
  ) async {
    final currentSlot = RoutineSlot.firstFromValue(item.routineSlot);
    final pickResult = await showRoutineSlotPickerDialog(
      context: context,
      currentSlot: currentSlot,
    );

    if (pickResult != null && pickResult.slot != currentSlot) {
      await ref
          .read(trackerRepositoryProvider)
          .moveTrackerItemRoutineSlot(
            trackerItemId: item.id,
            from: currentSlot,
            to: pickResult.slot,
          );
    }
  }

  Future<void> _confirmRemoveItem(
    BuildContext context,
    WidgetRef ref,
    TrackerItem item,
  ) async {
    final l10n = AppLocalizations.of(context);
    final localizedTitle = DailyAmalL10nHelper.localizeItemTitle(
      context,
      item.title,
    );
    final confirmed = await _showConfirmDialog(
      context: context,
      title: l10n.archiveItemTitle,
      message: l10n.archiveItemMessage(localizedTitle),
    );

    if (confirmed) {
      await ref
          .read(trackerArchiveControllerProvider)
          .archiveTrackerItem(item.id);
    }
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

Future<bool> _showConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
}) async {
  final l10n = AppLocalizations.of(context);
  final result = await showPremiumConfirmDialog(
    context: context,
    title: title,
    content: message,
    cancelText: l10n.cancel,
    confirmText: l10n.archive,
    isDanger: true,
  );

  return result ?? false;
}
