import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../core/utils/app_time_formatter.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../providers/selected_dhikr_item_controller.dart';
import '../utils/dhikr_l10n_helper.dart';
import 'dhikr_helpers.dart';
import '../../widgets/arabic_name.dart';

class DhikrSelectorCarousel extends ConsumerWidget {
  const DhikrSelectorCarousel({
    required this.items,
    required this.logsByItemId,
    required this.categories,
    this.selectedId,
    super.key,
  });

  final List<TrackerItem> items;
  final Map<String, DhikrLog> logsByItemId;
  final List<TrackerCategory> categories;

  /// The highlighted dhikr when the page decides it (the by-time view);
  /// else the picked one or the first.
  final String? selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedItemId = ref.watch(selectedDhikrItemIdProvider);
    final tokens = context.tokens;

    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    final effectiveSelectedId =
        selectedId ?? selectedItemId ?? items.firstOrNull?.id;

    return SizedBox(
      height: 90,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        itemCount: items.length,
        separatorBuilder: (context, index) =>
            const SizedBox(width: AppSpacing.md),
        itemBuilder: (context, index) {
          final item = items[index];
          final log = logsByItemId[item.id];
          final category = findDhikrCategory(categories, item.categoryId);
          final isSelected = item.id == effectiveSelectedId;
          final completed = log?.completedCount ?? 0;
          final target = dhikrTargetFor(item, log);

          return _CarouselCard(
            item: item,
            category: category,
            completed: completed,
            target: target,
            isSelected: isSelected,
            onTap: () =>
                ref.read(selectedDhikrItemIdProvider.notifier).select(item.id),
            tokens: tokens,
          );
        },
      ),
    );
  }
}

class _CarouselCard extends StatelessWidget {
  const _CarouselCard({
    required this.item,
    required this.category,
    required this.completed,
    required this.target,
    required this.isSelected,
    required this.onTap,
    required this.tokens,
  });

  final TrackerItem item;
  final TrackerCategory? category;
  final int completed;
  final int target;
  final bool isSelected;
  final VoidCallback onTap;
  final AppThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final primaryColor = isSelected ? tokens.dhikrAccent : tokens.textSecondary;
    final bgColor = isSelected
        ? tokens.dhikrAccent.withValues(alpha: 0.1)
        : tokens.cardBackgroundSoft;
    final borderColor = isSelected ? tokens.dhikrAccent : tokens.borderColor;

    final progress = target == 0 ? 0.0 : (completed / target).clamp(0.0, 1.0);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 140,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: bgColor,
          gradient: isSelected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    tokens.dhikrAccent.withValues(alpha: 0.15),
                    tokens.dhikrAccent.withValues(alpha: 0.05),
                  ],
                )
              : null,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: borderColor, width: isSelected ? 1.5 : 1),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: tokens.dhikrAccent.withValues(alpha: 0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [
                  BoxShadow(
                    color: tokens.shadowColor.withValues(alpha: 0.02),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                PremiumRoundBadge(
                  icon: dhikrIconForKey(item.iconKey),
                  color: primaryColor,
                  size: 24,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    AppTimeFormatter.localizeDigits(
                      '$completed${target > 0 ? '/$target' : ''}',
                      AppLocalizations.of(context).localeName,
                    ),
                    style: textTheme.labelSmall?.copyWith(
                      color: primaryColor,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
            const Spacer(),
            ArabicAwareName(
              DhikrL10nHelper.localizeItemTitle(context, item.title),
              enlargeOnTap: false,
              style: textTheme.labelMedium?.copyWith(
                color: tokens.textPrimary,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (target > 0) ...[
              const SizedBox(height: AppSpacing.xs),
              PremiumProgressBar(
                progress: progress,
                color: primaryColor,
                height: 4,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
