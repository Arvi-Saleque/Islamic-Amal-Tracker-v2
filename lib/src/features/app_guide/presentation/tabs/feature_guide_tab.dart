import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../application/app_guide_providers.dart';
import '../../data/app_guide_repository.dart';
import '../pages/feature_detail_page.dart';

import '../../../settings/presentation/widgets/replay_onboarding_card.dart';
import '../app_guide_showcase.dart';

class FeatureGuideTab extends ConsumerStatefulWidget {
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
  ConsumerState<FeatureGuideTab> createState() => _FeatureGuideTabState();
}

class _FeatureGuideTabState extends ConsumerState<FeatureGuideTab> {
  @override
  void initState() {
    super.initState();
    widget.searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    widget.searchController.removeListener(_onSearchChanged);
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final allCategories = ref
        .watch(appGuideRepositoryProvider)
        .getFeatureCategories(l10n, context.tokens);
    final viewedFeatures = ref.watch(viewedFeaturesProvider).value ?? {};
    final query = widget.searchController.text.trim().toLowerCase();

    final categories = query.isEmpty
        ? allCategories
        : allCategories.where((c) {
            return c.title.toLowerCase().contains(query) ||
                c.description.toLowerCase().contains(query);
          }).toList();

    final tourConfig = AppGuideShowcase.config(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpacing.md),
          AppGuideShowcase.buildTarget(
            config: tourConfig,
            targetId: AppGuideShowcaseTargetId.searchBar,
            child: TextField(
              controller: widget.searchController,
              style: TextStyle(color: tokens.textPrimary, fontSize: 14),
              decoration: InputDecoration(
                hintText: l10n.showcaseAppGuideSearchTitle,
                hintStyle: TextStyle(color: tokens.textMuted, fontSize: 14),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: tokens.primaryAccent,
                ),
                suffixIcon: query.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          Icons.clear_rounded,
                          color: tokens.textMuted,
                          size: 18,
                        ),
                        onPressed: () => widget.searchController.clear(),
                      )
                    : null,
                filled: true,
                fillColor: tokens.cardBackground,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(tokens.cardRadius),
                  borderSide: BorderSide(color: tokens.borderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(tokens.cardRadius),
                  borderSide: BorderSide(color: tokens.borderColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(tokens.cardRadius),
                  borderSide: BorderSide(
                    color: tokens.primaryAccent,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppGuideShowcase.buildTarget(
            config: tourConfig,
            targetId: AppGuideShowcaseTargetId.progressSummary,
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: tokens.primaryAccent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(tokens.cardRadius),
                border: Border.all(
                  color: tokens.primaryAccent.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.auto_graph_rounded,
                            color: tokens.primaryAccent,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n.showcaseAppGuideProgressTitle,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: tokens.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        AppNumberFormatter.localizeDigits(
                          '${widget.viewedCount} / ${widget.totalCount}',
                          l10n.localeName,
                        ),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: tokens.primaryAccent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: widget.totalCount > 0
                          ? (widget.viewedCount / widget.totalCount).clamp(
                              0.0,
                              1.0,
                            )
                          : 0.0,
                      backgroundColor: tokens.borderColor,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        tokens.primaryAccent,
                      ),
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppGuideShowcase.buildTarget(
            config: tourConfig,
            targetId: AppGuideShowcaseTargetId.interactiveReplay,
            child: const ReplayOnboardingCard(),
          ),
          const SizedBox(height: AppSpacing.md),
          ...categories.map((category) {
            final isViewed = viewedFeatures.contains(category.id);
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _buildFeatureCard(
                context,
                category,
                tokens,
                isViewed,
                l10n,
              ),
            );
          }),
        ],
      ),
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
                        Flexible(
                          child: Text(
                            category.title,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: tokens.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
                        fontSize: 12,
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
