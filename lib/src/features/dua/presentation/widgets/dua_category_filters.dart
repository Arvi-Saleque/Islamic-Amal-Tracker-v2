import 'package:flutter/material.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../providers/selected_dua_filter_controller.dart';

class DuaCategoryFilters extends StatelessWidget {
  const DuaCategoryFilters({
    required this.categories,
    required this.selectedFilter,
    required this.favoriteCount,
    required this.onSelected,
    super.key,
  });

  final List<DuaCategory> categories;
  final String? selectedFilter;
  final int favoriteCount;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          PremiumCategoryChip(
            label: l10n.allDuas,
            icon: Icons.apps_rounded,
            selected: selectedFilter == null,
            accent: tokens.dua,
            onSelected: (_) => onSelected(null),
          ),
          const SizedBox(width: AppSpacing.sm),
          PremiumCategoryChip(
            label: l10n.favoriteDuas,
            icon: Icons.favorite_rounded,
            selected: selectedFilter == favoriteDuaFilterId,
            accent: tokens.dua,
            onSelected: favoriteCount > 0
                ? (_) => onSelected(favoriteDuaFilterId)
                : null,
          ),
          const SizedBox(width: AppSpacing.sm),
          for (final category in categories) ...[
            PremiumCategoryChip(
              label: category.name,
              icon: duaIconForKey(category.iconKey),
              selected: selectedFilter == category.id,
              accent: tokens.dua,
              onSelected: (_) => onSelected(category.id),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}

IconData duaIconForKey(String iconKey) {
  return switch (iconKey) {
    'auto_awesome' => Icons.auto_awesome_rounded,
    'brightness_3' => Icons.brightness_3_rounded,
    'school' => Icons.school_outlined,
    'menu_book' => Icons.menu_book_rounded,
    _ => Icons.volunteer_activism_rounded,
  };
}
