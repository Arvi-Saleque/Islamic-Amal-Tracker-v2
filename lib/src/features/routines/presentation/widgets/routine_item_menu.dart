import '../../../../core/platform/app_platform.dart';
import '../../../challenge/data/challenge_cards.dart';
import '../../../challenge/presentation/challenge_card_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/database/routine_time_key.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../reminders/presentation/providers/reminders_providers.dart';
import '../../../routine_times/presentation/item_reminder_sheet.dart';
import '../../../tracker/data/tracker_repository.dart';
import '../../../tracker/presentation/controllers/tracker_archive_controller.dart';
import '../sheets/routine_habit_name_dialog.dart';
import '../sheets/routine_slot_picker_dialog.dart';
import 'routine_helpers.dart';

enum _RoutineItemAction {
  rename,
  times,
  reminder,
  toHabit,
  toAmal,
  delete,
  remove,
}

/// The ⋮ menu of a routine item card. Every item can have its own reminder
/// and can leave this time ([onRemove]); an amal can become a habit; a habit
/// (it lives only in the routine) is managed here: name, times, back to
/// amal, delete.
class RoutineItemMenu extends ConsumerWidget {
  const RoutineItemMenu({
    required this.item,
    required this.title,
    required this.onRemove,
    super.key,
  });

  final TrackerItem item;

  /// [item]'s name as the card shows it.
  final String title;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final kind = routineItemCategory(item);
    final isHabit = kind == RoutineItemCategory.habit;
    final canBeHabit =
        kind == RoutineItemCategory.amal &&
        item.section == TrackerSection.dailyAmal.value;

    PopupMenuItem<_RoutineItemAction> entry(
      _RoutineItemAction action,
      IconData icon,
      String label, {
      bool danger = false,
    }) {
      final color = danger ? colorScheme.error : colorScheme.onSurface;
      return PopupMenuItem(
        value: action,
        child: Row(
          children: [
            Icon(icon, color: danger ? colorScheme.error : null, size: 18),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                label,
                style: textTheme.bodyMedium?.copyWith(color: color),
              ),
            ),
          ],
        ),
      );
    }

    return PopupMenuButton<_RoutineItemAction>(
      tooltip: l10n.moreOptions,
      icon: Icon(
        Icons.more_vert_rounded,
        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
        size: 20,
      ),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 40, maxWidth: 240),
      onSelected: (action) => _run(context, ref, action),
      itemBuilder: (ctx) => [
        // Every item can have its own reminder here (2026-12-04, the user:
        // the time's automatic reminder is not enough for one task). None
        // in the browser build.
        if (hasDeviceReminders)
          entry(
            _RoutineItemAction.reminder,
            Icons.notifications_active_outlined,
            l10n.reminder,
          ),
        if (isHabit) ...[
          entry(
            _RoutineItemAction.rename,
            Icons.edit_outlined,
            l10n.routineRenameItem,
          ),
          entry(
            _RoutineItemAction.times,
            Icons.schedule_rounded,
            l10n.routineChangeTimes,
          ),
          entry(
            _RoutineItemAction.toAmal,
            Icons.task_alt_rounded,
            l10n.routineMoveToAmal,
          ),
        ],
        if (canBeHabit)
          entry(
            _RoutineItemAction.toHabit,
            Icons.repeat_rounded,
            l10n.routineMoveToHabit,
          ),
        entry(
          _RoutineItemAction.remove,
          Icons.remove_circle_outline_rounded,
          l10n.removeFromRoutine,
          danger: true,
        ),
        if (isHabit)
          entry(
            _RoutineItemAction.delete,
            Icons.delete_outline_rounded,
            l10n.routineDeleteHabit,
            danger: true,
          ),
      ],
    );
  }

  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    _RoutineItemAction action,
  ) async {
    final l10n = AppLocalizations.of(context);
    final repository = ref.read(trackerRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    void tell(String text) {
      messenger
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
        );
    }

    switch (action) {
      case _RoutineItemAction.remove:
        // The challenge's morning/evening cards keep their Fajr and
        // Maghrib times until it ends.
        if (isLockedChallengeCard(item, DateTime.now())) {
          showChallengeCardNoRemove(context);
          return;
        }
        onRemove();
      case _RoutineItemAction.rename:
        final name = await showRoutineHabitNameDialog(
          context,
          title: l10n.routineRenameItem,
          initial: item.title,
        );
        if (name == null || name == item.title) return;
        await repository.renameTrackerItem(item.id, name);
      case _RoutineItemAction.times:
        if (isLockedChallengeCard(item, DateTime.now())) {
          showChallengeCardLocked(context);
          return;
        }
        final picked = await showRoutineSlotPickerDialog(
          context: context,
          currentKeys: RoutineTimeKey.listFromValue(item.routineSlot),
        );
        if (picked == null) return;
        await repository.setItemTimeKeys(
          trackerItemId: item.id,
          keys: picked.keys,
        );
      case _RoutineItemAction.reminder:
        final reminder = ref
            .read(allRemindersProvider)
            .value
            ?.where(
              (rule) =>
                  rule.targetType == ReminderTargetType.trackerItem.value &&
                  rule.targetId == item.id,
            )
            .firstOrNull;
        await showItemReminderSheet(
          context,
          item: item,
          title: title,
          accent: context.tokens.primaryAccent,
          reminder: reminder,
        );
      case _RoutineItemAction.toHabit:
        await repository.setRoutineHabit(item.id, habit: true);
        tell(l10n.routineMovedToHabit);
      case _RoutineItemAction.toAmal:
        await repository.setRoutineHabit(item.id, habit: false);
        tell(l10n.routineMovedToAmal);
      case _RoutineItemAction.delete:
        if (isProtectedChallengeCard(item, DateTime.now())) {
          showChallengeCardNoRemove(context);
          return;
        }
        final confirmed = await showPremiumConfirmDialog(
          context: context,
          title: l10n.routineDeleteHabit,
          content: l10n.routineDeleteHabitBody(title),
          cancelText: l10n.cancel,
          confirmText: l10n.delete,
        );
        if (confirmed != true) return;
        await ref
            .read(trackerArchiveControllerProvider)
            .archiveTrackerItem(item.id);
    }
  }
}
