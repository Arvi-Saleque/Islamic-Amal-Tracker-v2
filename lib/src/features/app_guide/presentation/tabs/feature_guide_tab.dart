import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../application/app_guide_providers.dart';
import '../../data/app_guide_repository.dart';
import '../pages/feature_detail_page.dart';

class FeatureGuideTab extends ConsumerWidget {
  const FeatureGuideTab({
    required this.progress,
    required this.viewedCount,
    required this.totalCount,
    required this.searchController,
    super.key,
  });

  final double progress;
  final int viewedCount;
  final int totalCount;
  final TextEditingController searchController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.tokens;
    final categories = ref.watch(appGuideRepositoryProvider).getFeatureCategories(l10n);
    final viewedFeatures = ref.watch(viewedFeaturesProvider).value ?? {};

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildWelcomeCard(tokens, l10n),
          const SizedBox(height: AppSpacing.lg),
          _buildSearchSection(tokens, l10n),
          const SizedBox(height: AppSpacing.lg),
          ...categories.map((category) {
            final isViewed = viewedFeatures.contains(category.id);
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _buildFeatureCard(context, category, tokens, isViewed, l10n),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildWelcomeCard(AppThemeTokens tokens, AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: tokens.primaryAccent.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.primaryAccent.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.appGuideLearnAppUsage,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: tokens.textPrimary,
              fontFamily: 'Kalpurush',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.appGuideLearnAppUsageDesc,
            style: TextStyle(
              fontSize: 14,
              color: tokens.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.appGuideProgressText(viewedCount, totalCount),
                style: TextStyle(
                  fontSize: 12,
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '$viewedCount/$totalCount',
                style: TextStyle(
                  fontSize: 12,
                  color: tokens.primaryAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: progress,
            backgroundColor: tokens.primaryAccent.withValues(alpha: 0.2),
            valueColor: AlwaysStoppedAnimation<Color>(tokens.primaryAccent),
            borderRadius: BorderRadius.circular(4),
            minHeight: 8,
          ),
        ],
      ),
    );
  }

  Widget _buildSearchSection(AppThemeTokens tokens, AppLocalizations l10n) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 48,
            decoration: BoxDecoration(
              color: tokens.cardBackground,
              borderRadius: BorderRadius.circular(tokens.cardRadius),
              border: Border.all(color: tokens.borderColor),
            ),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              children: [
                Icon(Icons.search_rounded, color: tokens.textSecondary, size: 20),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: TextField(
                    controller: searchController,
                    decoration: InputDecoration(
                      hintText: l10n.appGuideSearchHint,
                      hintStyle: TextStyle(
                        color: tokens.textSecondary,
                        fontSize: 14,
                      ),
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            color: tokens.cardBackground,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(color: tokens.borderColor),
          ),
          child: Row(
            children: [
              Icon(Icons.filter_list_rounded, color: tokens.textPrimary, size: 20),
              const SizedBox(width: 8),
              Text(
                l10n.appGuideFilter,
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureCard(
    BuildContext context,
    dynamic category,
    AppThemeTokens tokens,
    bool isViewed,
    AppLocalizations l10n,
  ) {
    return Material(
      color: tokens.cardBackground,
      borderRadius: BorderRadius.circular(tokens.cardRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => FeatureDetailPage(categoryId: category.id),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            border: Border.all(color: tokens.borderColor),
            borderRadius: BorderRadius.circular(tokens.cardRadius),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: category.colorAccent.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  category.icon,
                  color: category.colorAccent,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          category.title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: tokens.textPrimary,
                          ),
                        ),
                        if (isViewed) ...[
                          const SizedBox(width: 8),
                          Icon(
                            Icons.check_circle_rounded,
                            color: tokens.successColor,
                            size: 14,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      category.description,
                      style: TextStyle(
                        fontSize: 12,
                        color: tokens.textSecondary,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: tokens.primaryAccent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.appGuideDetails,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: tokens.primaryAccent,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: tokens.primaryAccent,
                      size: 14,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
