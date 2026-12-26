import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/routine_time_key.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/platform/app_platform.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../routines/presentation/routines_screen.dart';
import '../../../data/tracker_repository.dart';
import '../../controllers/tracker_archive_controller.dart';
import '../models/reading_item_action.dart';
import '../sheets/add_edit_reading_sheet.dart';
import '../../../../routine_times/presentation/item_reminder_sheet.dart';
import '../../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../../../challenge/data/challenge_cards.dart';
import '../../../../challenge/presentation/challenge_card_badge.dart';

class ReadingItemMenu extends StatelessWidget {
  const ReadingItemMenu({
    required this.item,
    required this.reminder,
    super.key,
  });

  final TrackerItem item;
  final ReminderRule? reminder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PopupMenuButton<ReadingItemAction>(
      tooltip: '',
      onSelected: (action) async {
        // Challenge 2's Quran items keep their target and times, and stay,
        // until it ends (the owner, 2026-12-25).
        if ((action == ReadingItemAction.edit ||
                action == ReadingItemAction.routine) &&
            isLockedChallengeCard(item, DateTime.now())) {
          showChallengeCardLocked(context);
          return;
        }
        if (action == ReadingItemAction.remove &&
            isProtectedChallengeCard(item, DateTime.now())) {
          showChallengeCardNoRemove(context);
          return;
        }
        switch (action) {
          case ReadingItemAction.edit:
            await showAppBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              useRootNavigator: true,
              builder: (context) => AddEditReadingSheet(item: item),
            );
          case ReadingItemAction.reminder:
            await showItemReminderSheet(
              context,
              item: item,
              title: item.title,
              accent: context.tokens.readingAccent,
              reminder: reminder,
            );
          case ReadingItemAction.routine:
            if (!context.mounted) return;
            final current = RoutineTimeKey.listFromValue(item.routineSlot);
            final result = await showRoutineSlotPickerDialog(
              context: context,
              currentKeys: current,
            );
            // Every picked time (an item may be in several).
            if (result != null &&
                RoutineTimeKey.joinValue(result.keys) !=
                    RoutineTimeKey.joinValue(current) &&
                context.mounted) {
              await ProviderScope.containerOf(context, listen: false)
                  .read(trackerRepositoryProvider)
                  .setItemTimeKeys(trackerItemId: item.id, keys: result.keys);
            }
          case ReadingItemAction.remove:
            final confirmed = await showReadingConfirmDialog(
              context: context,
              title: l10n.removeReadingTitle,
              message: l10n.removeReadingMessage(item.title),
            );
            if (confirmed && context.mounted) {
              await ProviderScope.containerOf(context, listen: false)
                  .read(trackerArchiveControllerProvider)
                  .archiveTrackerItem(item.id);
            }
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(value: ReadingItemAction.edit, child: Text(l10n.edit)),
        if (hasDeviceReminders)
          PopupMenuItem(
            value: ReadingItemAction.reminder,
            child: Text(l10n.reminder),
          ),
        PopupMenuItem(
          value: ReadingItemAction.routine,
          child: Text(l10n.assignToRoutine),
        ),
        PopupMenuItem(
          value: ReadingItemAction.remove,
          child: Text(l10n.archive),
        ),
      ],
    );
  }
}
