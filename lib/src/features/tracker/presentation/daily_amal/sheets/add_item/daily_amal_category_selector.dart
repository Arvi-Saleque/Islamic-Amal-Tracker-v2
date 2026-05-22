import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/database/app_database.dart';
import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';
import '../../utils/daily_amal_l10n_helper.dart';
import '../manage_daily_amal_categories_sheet.dart';

class DailyAmalCategorySelector extends StatelessWidget {
  const DailyAmalCategorySelector({
    required this.categories,
    required this.selectedCategoryId,
    required this.onChanged,
    super.key,
  });

  final AsyncValue<List<TrackerCategory>> categories;
  final String? selectedCategoryId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return categories.when(
      data: (categoryList) {
        final selectedValue =
            selectedCategoryId ??
            (categoryList.isEmpty ? null : categoryList.first.id);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PremiumDropdownField<String>(
              value: selectedValue,
              labelText: l10n.category,
              items: [for (final category in categoryList) category.id],
              itemLabelBuilder: (categoryId) =>
                  DailyAmalL10nHelper.localizeCategoryName(
                    context,
                    categoryList
                        .firstWhere((category) => category.id == categoryId)
                        .name,
                  ),
              onChanged: onChanged,
            ),
            const SizedBox(height: AppSpacing.xs),
            TextButton.icon(
              onPressed: () => showManageDailyAmalCategoriesSheet(context),
              icon: const Icon(Icons.tune_rounded),
              label: Text(l10n.manageCategories),
            ),
          ],
        );
      },
      error: (error, _) => PremiumErrorCard(message: error.toString()),
      loading: () => const PremiumLoadingCard(),
    );
  }
}
