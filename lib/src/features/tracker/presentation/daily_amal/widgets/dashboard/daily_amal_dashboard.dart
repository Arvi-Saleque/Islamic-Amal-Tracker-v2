import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/database/app_database.dart';
import '../../../../../../core/database/routine_time_key.dart';
import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';
import '../../../../data/tracker_repository.dart';
import '../../../controllers/tracker_archive_controller.dart';
import '../../providers/selected_daily_amal_category_controller.dart';
import '../../sheets/add_item/add_daily_amal_sheet.dart';
import '../../utils/daily_amal_l10n_helper.dart';
import '../../../../../routines/presentation/sheets/routine_slot_picker_dialog.dart';
import '../../../../../day_planner/domain/plan_block_time.dart';
import '../../../../../day_planner/presentation/providers/day_planner_providers.dart';
import '../../../../../home/presentation/providers/home_date_provider.dart';
import '../../../../../../core/utils/app_date_utils.dart';
import '../../../../../routine_times/domain/routine_time.dart';
import '../../../../../prayer/data/prayer_settings_repository.dart';
import '../../../../../routine_times/routine_times_providers.dart';
import '../../models/amal_time_group.dart';
import '../../providers/amal_view_controller.dart';
import '../sun_path/amal_sun_path_card.dart';
import '../category_filter_chips.dart';
import '../no_items_in_category_card.dart';
import '../timeline/timeline_amal_item.dart';
import '../../../amal_showcase.dart';
import '../../providers/amal_daily_progress_provider.dart';
import '../../../../../routine_times/presentation/item_reminder_sheet.dart';
import '../../../widgets/anytime_more_hint.dart';
import '../../../widgets/time_entries.dart';
import '../../../widgets/time_section_card.dart';
import '../../../widgets/time_section_chips.dart';
import '../../../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../../../../challenge/data/challenge_cards.dart';
import '../../../../../challenge/presentation/challenge_card_badge.dart';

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

    // The sun path: where each amal sits in the day and what time it is.
    final day = AppDateUtils.dateOnly(selectedDate);
    final isToday = day == ref.watch(todayDateProvider);
    final prayerDay = ref.watch(plannerPrayerDayProvider(day)).value;
    final prayers = prayerDay?.minutes ?? PrayerMinutes.fallback;
    final nowMinute = isToday
        ? plannerMinuteNow(
            ref.watch(minuteTickerProvider),
            prayerDay?.timezone ?? '',
          )
        : null;
    final currentGroup = nowMinute == null
        ? null
        : amalTimeGroupAt(nowMinute, prayers);
    // Built-in times at their defaults until the user's changes load.
    final times =
        ref.watch(routineTimesProvider).value ?? resolveRoutineTimes(const []);
    bool isDone(TrackerItem item) =>
        logsByItemId[item.id]?.isCompleted ?? false;
    // An amal is listed under every routine time it is in, like on the
    // routine page (2026-11-20); one tick, so it is done in all of them.
    // The headline still counts each amal once.
    final sections = itemsByEveryTime(items, times, prayers);
    final groupProgress = timeGroupProgress(
      sections,
      prayers,
      (item, _) => isDone(item) ? 1 : 0,
    );
    // Not picked yet: open at the time of day it is when that time has
    // amal, else the whole list.
    final choice =
        ref.watch(amalViewChoiceProvider) ??
        (currentGroup != null && groupProgress[currentGroup]!.total > 0
            ? AmalViewChoice.group(currentGroup)
            : const AmalViewChoice.all());
    final viewController = ref.read(amalViewChoiceProvider.notifier);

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
        if (choice.isAll && categoriesWithItems.isNotEmpty) ...[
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
          child: AmalSunPathCard(
            jumuah: ref.watch(jumuahOnDateProvider(selectedDate)),
            progress: groupProgress,
            completed: totalCompleted,
            total: total,
            selected: choice.group,
            isAll: choice.isAll,
            currentGroup: currentGroup,
            sunPosition: nowMinute == null
                ? null
                : amalSunPosition(nowMinute, prayers),
            nowMinute: nowMinute,
            onPickGroup: (group) =>
                viewController.pick(AmalViewChoice.group(group)),
            onPickAll: () => viewController.pick(const AmalViewChoice.all()),
          ),
        ),
        if (!choice.isAll)
          TimeSectionChips(
            sections: sectionsOfGroup(sections, choice.group, prayers),
            selectedKey: choice.timeKey,
            doneIn: (section) => section.items.where(isDone).length,
            onPick: (key) => viewController.pick(
              AmalViewChoice.group(choice.group!, timeKey: key),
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
        else if (!choice.isAll) ...[
          ..._timeSections(
            context,
            ref,
            sections: sectionsForChoice(sections, choice, prayers),
            categories: categories,
            logsByItemId: logsByItemId,
            remindersByItemId: remindersByItemId,
            selectedDate: selectedDate,
            prayers: prayers,
            openGroup: choice.group!,
            currentGroup: currentGroup,
            toggles: ref.watch(amalSectionToggleProvider),
            onToggle: (key, open) => ref
                .read(amalSectionToggleProvider.notifier)
                .toggle(key, open: open),
          ),
          if (showAnytimeMoreHint(choice, anytimeItemCount(sections)))
            AnytimeMoreHint(
              count: anytimeItemCount(sections),
              accent: tokens.amal,
              onTap: () => viewController.pick(
                const AmalViewChoice.group(AmalTimeGroup.anytime),
              ),
            ),
        ] else if (visibleItems.isEmpty)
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
    final itemWidget = _amalItem(
      context,
      ref,
      item: visibleItems[i],
      categories: categories,
      logsByItemId: logsByItemId,
      remindersByItemId: remindersByItemId,
      selectedDate: selectedDate,
      isFirst: i == 0,
      isLast: i == visibleItems.length - 1,
      index: i,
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

  Widget _amalItem(
    BuildContext context,
    WidgetRef ref, {
    required TrackerItem item,
    required List<TrackerCategory> categories,
    required Map<String, DailyAmalLog> logsByItemId,
    required Map<String, ReminderRule> remindersByItemId,
    required DateTime selectedDate,
    required bool isFirst,
    required bool isLast,
    required int index,
    String? sectionKey,
  }) {
    return TimelineAmalItem(
      key: ValueKey(sectionKey == null ? item.id : '${item.id}-$sectionKey'),
      item: item,
      category: _findCategory(categories, item.categoryId),
      isCompleted: logsByItemId[item.id]?.isCompleted ?? false,
      isFirst: isFirst,
      isLast: isLast,
      index: index,
      onEdit: () => _showEditItemSheet(context, item),
      onReminder: () =>
          _showReminderSheet(context, item, remindersByItemId[item.id]),
      onAssignToRoutine: () => _showAssignToRoutineSheet(context, ref, item),
      onRemove: () => _confirmRemoveItem(context, ref, item),
      onChanged: (value) async {
        try {
          await ref
              .read(trackerRepositoryProvider)
              .setDailyAmalCompletion(
                trackerItemId: item.id,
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
  }

  /// The by-time view: the picked prayer's routine times only (or the one
  /// picked in the chips), in day order, each open at first; a tap opens
  /// or closes one section.
  List<Widget> _timeSections(
    BuildContext context,
    WidgetRef ref, {
    required List<TimeSectionItems> sections,
    required List<TrackerCategory> categories,
    required Map<String, DailyAmalLog> logsByItemId,
    required Map<String, ReminderRule> remindersByItemId,
    required DateTime selectedDate,
    required PrayerMinutes prayers,
    required AmalTimeGroup openGroup,
    required AmalTimeGroup? currentGroup,
    required Map<String, bool> toggles,
    required void Function(String key, bool open) onToggle,
  }) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    if (sections.isEmpty) {
      return [
        PremiumEmptyState(
          icon: Icons.schedule_rounded,
          title: l10n.timeGroupEmpty,
          body: l10n.timeGroupEmptyBody,
          accentColor: tokens.amal,
        ),
      ];
    }
    final widgets = <Widget>[];
    for (final section in sections) {
      final time = section.time;
      final inSlot = section.items;
      final group = section.groupOn(prayers);
      final key = section.key;
      final open = amalSectionOpen(
        toggles,
        key,
        inPickedGroup: group == openGroup,
      );
      final done = inSlot
          .where((item) => logsByItemId[item.id]?.isCompleted ?? false)
          .length;
      widgets.add(
        TimeSectionCard(
          title: time == null
              ? l10n.amalSunAnytime
              : routineTimeName(
                  l10n,
                  time,
                  jumuah: ref.watch(jumuahOnDateProvider(selectedDate)),
                ),
          done: done,
          total: inSlot.length,
          isNow: group == currentGroup,
          open: open,
          onTap: () => onToggle(key, open),
          children: [
            for (var i = 0; i < inSlot.length; i++)
              _amalItem(
                context,
                ref,
                item: inSlot[i],
                categories: categories,
                logsByItemId: logsByItemId,
                remindersByItemId: remindersByItemId,
                selectedDate: selectedDate,
                isFirst: i == 0,
                isLast: i == inSlot.length - 1,
                index: i,
                sectionKey: key,
              ),
          ],
        ),
      );
      widgets.add(const SizedBox(height: AppSpacing.md));
    }
    return widgets;
  }

  Future<void> _showEditItemSheet(BuildContext context, TrackerItem item) {
    // Challenge 2's miswak and waqt dua items keep their times until it
    // ends (the owner, 2026-12-25).
    if (isLockedChallengeCard(item, DateTime.now())) {
      showChallengeCardLocked(context);
      return Future.value();
    }
    return showAppBottomSheet<void>(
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
    return showItemReminderSheet(
      context,
      item: item,
      title: DailyAmalL10nHelper.localizeItemTitle(context, item.title),
      accent: context.tokens.amal,
      reminder: reminder,
    );
  }

  Future<void> _showAssignToRoutineSheet(
    BuildContext context,
    WidgetRef ref,
    TrackerItem item,
  ) async {
    if (isLockedChallengeCard(item, DateTime.now())) {
      showChallengeCardLocked(context);
      return;
    }
    final current = RoutineTimeKey.listFromValue(item.routineSlot);
    final pickResult = await showRoutineSlotPickerDialog(
      context: context,
      currentKeys: current,
    );

    // Every picked time (an item may be in several).
    if (pickResult != null &&
        RoutineTimeKey.joinValue(pickResult.keys) !=
            RoutineTimeKey.joinValue(current)) {
      await ref
          .read(trackerRepositoryProvider)
          .setItemTimeKeys(trackerItemId: item.id, keys: pickResult.keys);
    }
  }

  Future<void> _confirmRemoveItem(
    BuildContext context,
    WidgetRef ref,
    TrackerItem item,
  ) async {
    // None of the challenge's items can be removed until it ends.
    if (isProtectedChallengeCard(item, DateTime.now())) {
      showChallengeCardNoRemove(context);
      return;
    }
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
