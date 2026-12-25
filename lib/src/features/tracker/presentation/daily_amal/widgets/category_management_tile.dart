import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../../controllers/tracker_archive_controller.dart';
import '../utils/daily_amal_l10n_helper.dart';
import '../models/daily_amal_item_action.dart';
import '../sheets/add_edit_daily_amal_category_sheet.dart';
import 'timeline/timeline_amal_item.dart';
import '../../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../../../challenge/data/challenge_cards.dart';
import '../../../../challenge/presentation/challenge_card_badge.dart';
import '../../../data/tracker_repository.dart';
import '../../../../../core/database/database_enums.dart';

class CategoryManagementTile extends ConsumerWidget {
  const CategoryManagementTile({required this.category, super.key});

  final TrackerCategory category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return PremiumListCard(
      leading: PremiumRoundIconBadge(
        icon: dailyAmalIconForKey(category.iconKey),
        accent: tokens.amal,
        size: AppIconSizes.badge,
      ),
      title: DailyAmalL10nHelper.localizeCategoryName(context, category.name),
      subtitle: category.isDefault ? l10n.defaultCategory : null,
      accent: tokens.amal,
      trailing: PopupMenuButton<DailyAmalItemAction>(
        tooltip: '',
        onSelected: (action) async {
          switch (action) {
            case DailyAmalItemAction.edit:
              await showAppBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                useRootNavigator: true,
                builder: (context) =>
                    AddEditDailyAmalCategorySheet(category: category),
              );
            case DailyAmalItemAction.remove:
              // Removing a category removes its items: not while it holds
              // one of the challenge's items.
              final today = DateTime.now();
              final items = await ref
                  .read(trackerRepositoryProvider)
                  .getItems(TrackerSection.dailyAmal);
              if (items.any(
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
                  DailyAmalL10nHelper.localizeCategoryName(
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
            case DailyAmalItemAction.reminder:
            case DailyAmalItemAction.assignToRoutine:
              break;
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            value: DailyAmalItemAction.edit,
            child: Text(l10n.edit),
          ),
          if (!category.isDefault)
            PopupMenuItem(
              value: DailyAmalItemAction.remove,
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
