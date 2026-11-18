import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/routine_time_key.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../routines/presentation/routines_screen.dart';
import '../../../data/tracker_repository.dart';
import '../../controllers/tracker_archive_controller.dart';
import '../models/reflection_item_action.dart';
import '../sheets/add_edit_reflection_sheet.dart';
import '../../../../routine_times/presentation/item_reminder_sheet.dart';

class ReflectionItemMenu extends StatelessWidget {
  const ReflectionItemMenu({
    required this.item,
    required this.reminder,
    super.key,
  });

  final TrackerItem item;
  final ReminderRule? reminder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PopupMenuButton<ReflectionItemAction>(
      tooltip: l10n.moreOptions,
      onSelected: (action) async {
        switch (action) {
          case ReflectionItemAction.edit:
            await showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              useRootNavigator: true,
              builder: (context) => AddEditReflectionSheet(item: item),
            );
          case ReflectionItemAction.reminder:
            await showItemReminderSheet(
              context,
              item: item,
              title: item.title,
              accent: context.tokens.reflectionAccent,
              reminder: reminder,
            );
          case ReflectionItemAction.routine:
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
          case ReflectionItemAction.remove:
            final confirmed = await showReflectionConfirmDialog(
              context: context,
              title: l10n.removeReflectionTitle,
              message: l10n.removeReflectionMessage(item.title),
            );
            if (confirmed && context.mounted) {
              await ProviderScope.containerOf(context, listen: false)
                  .read(trackerArchiveControllerProvider)
                  .archiveTrackerItem(item.id);
            }
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(value: ReflectionItemAction.edit, child: Text(l10n.edit)),
        PopupMenuItem(
          value: ReflectionItemAction.reminder,
          child: Text(l10n.reminder),
        ),
        PopupMenuItem(
          value: ReflectionItemAction.routine,
          child: Text(l10n.assignToRoutine),
        ),
        PopupMenuItem(
          value: ReflectionItemAction.remove,
          child: Text(l10n.archive),
        ),
      ],
    );
  }
}
