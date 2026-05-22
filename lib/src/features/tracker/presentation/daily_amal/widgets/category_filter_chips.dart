import 'package:flutter/material.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../utils/daily_amal_l10n_helper.dart';
import 'timeline_amal_item.dart';

class CategoryFilterChips extends StatelessWidget {
  const CategoryFilterChips({
    required this.categories,
    required this.selectedCategoryId,
    required this.onSelected,
    super.key,
  });

  final List<TrackerCategory> categories;
  final String? selectedCategoryId;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length + 1,
        separatorBuilder: (context, index) =>
            const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final isAll = index == 0;
          final category = isAll ? null : categories[index - 1];
          final selected = isAll
              ? selectedCategoryId == null
              : selectedCategoryId == category!.id;

          return PremiumCategoryChip(
            label: isAll
                ? l10n.all
                : DailyAmalL10nHelper.localizeCategoryName(
                    context,
                    category!.name,
                  ),
            icon: isAll
                ? Icons.grid_view_rounded
                : dailyAmalIconForKey(category!.iconKey),
            selected: selected,
            accent: context.tokens.amal,
            onSelected: (_) => onSelected(category?.id),
          );
        },
      ),
    );
  }
}
