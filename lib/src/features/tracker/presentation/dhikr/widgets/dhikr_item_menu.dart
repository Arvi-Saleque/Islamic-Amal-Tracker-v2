import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/platform/app_platform.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../controllers/tracker_archive_controller.dart';
import '../models/dhikr_item_action.dart';
import '../sheets/add_edit_dhikr_sheet.dart';
import '../utils/dhikr_l10n_helper.dart';
import '../../../../challenge/data/challenge_cards.dart';
import '../../../../challenge/presentation/challenge_card_badge.dart';
import '../../../../routine_times/presentation/item_reminder_sheet.dart';
import '../../../../settings/presentation/settings_detail_pages.dart';
import '../../../data/tracker_repository.dart';
import '../../../../reminders/data/dhikr_interval_service.dart';
import '../../../../../shared/widgets/layout/app_bottom_sheet.dart';

class DhikrItemMenu extends StatelessWidget {
  const DhikrItemMenu({required this.item, required this.reminder, super.key});

  final TrackerItem item;
  final ReminderRule? reminder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final localizedTitle = DhikrL10nHelper.localizeItemTitle(
      context,
      item.title,
    );

    return PopupMenuButton<DhikrItemAction>(
      tooltip: '',
      onSelected: (action) async {
        // The challenge's morning/evening cards keep their count and times
        // until it ends (the owner, 2026-12-11).
        if ((action == DhikrItemAction.edit ||
                action == DhikrItemAction.routine) &&
            isLockedChallengeCard(item, DateTime.now())) {
          showChallengeCardLocked(context);
          return;
        }
        // None of the challenge's 6 cards can be removed until it ends.
        if (action == DhikrItemAction.remove &&
            isProtectedChallengeCard(item, DateTime.now())) {
          showChallengeCardNoRemove(context);
          return;
        }
        switch (action) {
          case DhikrItemAction.edit:
            await showAppBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              useRootNavigator: true,
              builder: (context) => AddEditDhikrSheet(item: item),
            );
          case DhikrItemAction.reminder:
            // The app's Durood/Istighfar (and a dhikr their reminders count
            // into) keeps its reminders in one place: their settings, where
            // they are turned on or off (2026-12-07: from the card too).
            if (dhikrIntervalKindOf(item) != null ||
                dhikrReminderTargetOf(item) > 0) {
              await openDhikrIntervalSettings(context);
              return;
            }
            if (!context.mounted) return;
            await showItemReminderSheet(
              context,
              item: item,
              title: localizedTitle,
              accent: context.tokens.dhikr,
              reminder: reminder,
            );
          case DhikrItemAction.routine:
            if (!context.mounted) return;
            await showAppBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              useRootNavigator: true,
              builder: (context) => AddEditDhikrSheet(item: item),
            );
          case DhikrItemAction.remove:
            final confirmed = await showDhikrConfirmDialog(
              context: context,
              title: l10n.removeDhikrTitle,
              message: l10n.removeDhikrMessage(localizedTitle),
            );
            if (confirmed && context.mounted) {
              await ProviderScope.containerOf(context, listen: false)
                  .read(trackerArchiveControllerProvider)
                  .archiveTrackerItem(item.id);
            }
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(value: DhikrItemAction.edit, child: Text(l10n.edit)),
        if (hasDeviceReminders)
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

/// The Durood/Istighfar reminders' settings (on/off, how often, how many):
/// the same page as Settings' "দরুদ ও ইস্তিগফার রিমাইন্ডার", opened from a
/// Durood/Istighfar card's menu and the add-dhikr sheet.
Future<void> openDhikrIntervalSettings(BuildContext context) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const RemindersSettingsPage()),
  );
}
