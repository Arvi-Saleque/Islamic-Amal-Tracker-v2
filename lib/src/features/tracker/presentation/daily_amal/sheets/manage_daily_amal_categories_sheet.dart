import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../providers/selected_daily_amal_category_controller.dart';
import '../widgets/category_management_tile.dart';
import 'add_edit_daily_amal_category_sheet.dart';
import '../../../../../shared/widgets/layout/app_bottom_sheet.dart';

class ManageDailyAmalCategoriesSheet extends ConsumerWidget {
  const ManageDailyAmalCategoriesSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final categories = ref.watch(dailyAmalScreenCategoriesProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.manageCategories,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              FilledButton.icon(
                onPressed: () => _showCategorySheet(context),
                icon: const Icon(Icons.add),
                label: Text(l10n.addCategory),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          categories.when(
            data: (categoryList) => Column(
              children: [
                for (final category in categoryList) ...[
                  CategoryManagementTile(category: category),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
            ),
            error: (error, _) => PremiumErrorCard(message: error.toString()),
            loading: () => const PremiumLoadingCard(),
          ),
        ],
      ),
    );
  }

  Future<void> _showCategorySheet(
    BuildContext context, {
    TrackerCategory? category,
  }) {
    return showAppBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      builder: (context) => AddEditDailyAmalCategorySheet(category: category),
    );
  }
}

Future<void> showManageDailyAmalCategoriesSheet(BuildContext context) {
  return showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (context) => const ManageDailyAmalCategoriesSheet(),
  );
}
