import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../reminders/presentation/reminder_sheet.dart';
import '../../../../routines/presentation/routines_screen.dart';
import '../../../data/tracker_repository.dart';
import '../models/dhikr_item_action.dart';
import '../sheets/add_edit_dhikr_sheet.dart';

class DhikrItemMenu extends StatelessWidget {
  const DhikrItemMenu({required this.item, required this.reminder, super.key});

  final TrackerItem item;
  final ReminderRule? reminder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PopupMenuButton<DhikrItemAction>(
      tooltip: '',
      onSelected: (action) async {
        switch (action) {
          case DhikrItemAction.edit:
            await showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              builder: (context) => AddEditDhikrSheet(item: item),
            );
          case DhikrItemAction.reminder:
            await showDialog<void>(
              context: context,
              barrierDismissible: true,
              builder: (context) => ReminderSheet(
                targetType: ReminderTargetType.trackerItem,
                targetId: item.id,
                title: item.title,
                accentColor: context.tokens.dhikr,
                icon: Icons.notifications_active_outlined,
                reminder: reminder,
              ),
            );
          case DhikrItemAction.routine:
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
          case DhikrItemAction.remove:
            final confirmed = await showDhikrConfirmDialog(
              context: context,
              title: l10n.removeDhikrTitle,
              message: l10n.removeDhikrMessage(item.title),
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
        PopupMenuItem(value: DhikrItemAction.edit, child: Text(l10n.edit)),
        PopupMenuItem(
          value: DhikrItemAction.reminder,
          child: Text(l10n.reminder),
        ),
        PopupMenuItem(
          value: DhikrItemAction.routine,
          child: Text(l10n.assignToRoutine),
        ),
        PopupMenuItem(value: DhikrItemAction.remove, child: Text(l10n.archive)),
      ],
    );
  }
}
