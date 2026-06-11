import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../../../data/tracker_repository.dart';
import '../providers/selected_reflection_date_controller.dart';
import 'add_edit_reflection_category_sheet.dart';

enum _ReflectionCategoryAction { edit, remove }

class ManageReflectionCategoriesSheet extends ConsumerWidget {
  const ManageReflectionCategoriesSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final categories = ref.watch(reflectionCategoriesProvider);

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
                  _ReflectionCategoryManagementTile(category: category),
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
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      builder: (context) => AddEditReflectionCategorySheet(category: category),
    );
  }
}

class _ReflectionCategoryManagementTile extends ConsumerWidget {
  const _ReflectionCategoryManagementTile({required this.category});

  final TrackerCategory category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return PremiumListCard(
      leading: PremiumRoundIconBadge(
        icon: Icons.lock_outline_rounded,
        accent: tokens.reflectionAccent,
        size: AppIconSizes.badge,
      ),
      title: category.name,
      subtitle: category.isDefault ? l10n.defaultCategory : null,
      accent: tokens.reflectionAccent,
      trailing: PopupMenuButton<_ReflectionCategoryAction>(
        tooltip: '',
        onSelected: (action) async {
          switch (action) {
            case _ReflectionCategoryAction.edit:
              await showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                useRootNavigator: true,
                builder: (context) =>
                    AddEditReflectionCategorySheet(category: category),
              );
            case _ReflectionCategoryAction.remove:
              final confirmed = await _showConfirmDialog(
                context: context,
                title: l10n.archiveCategoryTitle,
                message: l10n.archiveCategoryMessage(category.name),
              );
              if (confirmed) {
                await ref
                    .read(trackerRepositoryProvider)
                    .archiveCategory(category.id);
              }
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            value: _ReflectionCategoryAction.edit,
            child: Text(l10n.edit),
          ),
          PopupMenuItem(
            value: _ReflectionCategoryAction.remove,
            child: Text(l10n.archive),
          ),
        ],
      ),
    );
  }

  Future<bool> _showConfirmDialog({
    required BuildContext context,
    required String title,
    required String message,
  }) async {
    final l10n = AppLocalizations.of(context);
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.archive),
          ),
        ],
      ),
    );

    return result ?? false;
  }
}

Future<void> showManageReflectionCategoriesSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (context) => const ManageReflectionCategoriesSheet(),
  );
}
