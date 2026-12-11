import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../../controllers/tracker_archive_controller.dart';
import '../../../data/tracker_repository.dart';
import '../../../../challenge/data/challenge_cards.dart';
import '../../../../challenge/presentation/challenge_card_badge.dart';
import '../utils/dhikr_l10n_helper.dart';
import '../models/dhikr_item_action.dart';
import '../sheets/add_edit_dhikr_category_sheet.dart';
import 'dhikr_helpers.dart';
import '../../../../../shared/widgets/layout/app_bottom_sheet.dart';

class DhikrCategoryManagementTile extends ConsumerWidget {
  const DhikrCategoryManagementTile({required this.category, super.key});

  final TrackerCategory category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return PremiumListCard(
      leading: PremiumRoundIconBadge(
        icon: dhikrIconForKey(category.iconKey),
        accent: tokens.dhikr,
        size: AppIconSizes.badge,
      ),
      title: DhikrL10nHelper.localizeCategoryName(context, category.name),
      subtitle: category.isDefault ? l10n.defaultCategory : null,
      accent: tokens.dhikr,
      trailing: category.isDefault
          ? null
          : PopupMenuButton<DhikrItemAction>(
              tooltip: '',
              onSelected: (action) async {
                switch (action) {
                  case DhikrItemAction.edit:
                    await showAppBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      useSafeArea: true,
                      useRootNavigator: true,
                      builder: (context) =>
                          AddEditDhikrCategorySheet(category: category),
                    );
                  case DhikrItemAction.remove:
                    // Removing a category removes its cards: not while it
                    // holds one of the challenge's 6 cards.
                    final today = DateTime.now();
                    final cards = await ref
                        .read(trackerRepositoryProvider)
                        .getItems(TrackerSection.dhikr);
                    if (cards.any(
                      (item) =>
                          item.categoryId == category.id &&
                          isProtectedChallengeCard(item, today),
                    )) {
                      if (context.mounted) showChallengeCardNoRemove(context);
                      return;
                    }
                    if (!context.mounted) return;
                    final confirmed = await _showConfirmDialog(
                      context: context,
                      title: l10n.archiveCategoryTitle,
                      message: l10n.archiveCategoryMessage(
                        DhikrL10nHelper.localizeCategoryName(
                          context,
                          category.name,
                        ),
                      ),
                    );
                    if (confirmed) {
                      await ref
                          .read(trackerArchiveControllerProvider)
                          .archiveCategory(category.id);
                    }
                  case DhikrItemAction.reminder:
                  case DhikrItemAction.routine:
                    break;
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: DhikrItemAction.edit,
                  child: Text(l10n.edit),
                ),
                PopupMenuItem(
                  value: DhikrItemAction.remove,
                  child: Text(l10n.archive),
                ),
              ],
            ),
    );
  }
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
