import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';
import '../../providers/selected_dhikr_date_controller.dart';
import '../../utils/dhikr_l10n_helper.dart';

class DhikrCategorySelector extends ConsumerWidget {
  const DhikrCategorySelector({
    required this.selectedCategoryId,
    required this.onChanged,
    super.key,
  });

  final String? selectedCategoryId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final categories = ref.watch(dhikrCategoriesProvider);

    return categories.when(
      data: (categoryList) {
        final selectedValue =
            selectedCategoryId ??
            (categoryList.isEmpty ? null : categoryList.first.id);

        return PremiumDropdownField<String>(
          value: selectedValue,
          labelText: l10n.category,
          items: [for (final category in categoryList) category.id],
          itemLabelBuilder: (categoryId) {
            final category = categoryList.firstWhere(
              (category) => category.id == categoryId,
            );
            return DhikrL10nHelper.localizeCategoryName(context, category.name);
          },
          onChanged: onChanged,
        );
      },
      error: (error, _) => PremiumErrorCard(message: error.toString()),
      loading: () => const PremiumLoadingCard(),
    );
  }
}
