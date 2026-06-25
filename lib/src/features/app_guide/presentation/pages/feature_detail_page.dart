import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../application/app_guide_providers.dart';
import '../../data/app_guide_repository.dart';
import '../../domain/feature_guide.dart';

class FeatureDetailPage extends ConsumerStatefulWidget {
  const FeatureDetailPage({required this.categoryId, super.key});

  final String categoryId;

  @override
  ConsumerState<FeatureDetailPage> createState() => _FeatureDetailPageState();
}

class _FeatureDetailPageState extends ConsumerState<FeatureDetailPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(appGuideRepositoryProvider).markFeatureViewed(widget.categoryId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.tokens;
    final detail = ref
        .watch(appGuideRepositoryProvider)
        .getFeatureDetail(widget.categoryId, l10n);
    final category = ref
        .watch(appGuideRepositoryProvider)
        .getFeatureCategories(l10n)
        .firstWhere(
          (c) => c.id == widget.categoryId,
          orElse: () => FeatureCategory(
            id: '',
            icon: Icons.help_outline,
            title: l10n.appGuideUnknown,
            description: '',
            colorAccent: Colors.grey,
          ),
        );

    if (detail == null) {
      return Scaffold(
        appBar: AppBar(title: Text(category.title)),
        body: Center(child: Text(l10n.appGuideDetailsNotFound)),
      );
    }

    final isViewed =
        ref.watch(viewedFeaturesProvider).value?.contains(category.id) ?? false;

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        backgroundColor: tokens.cardBackground,
        title: Text(
          category.title,
          style: TextStyle(
            color: tokens.textPrimary,
            fontWeight: FontWeight.bold,
            fontFamily: 'Kalpurush',
          ),
        ),
        iconTheme: IconThemeData(color: tokens.textPrimary),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.bookmark_border_rounded),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: tokens.cardBackground,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: category.colorAccent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(tokens.cardRadius),
                  ),
                  child: Icon(
                    category.icon,
                    size: 40,
                    color: category.colorAccent,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category.title,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: tokens.textPrimary,
                          fontFamily: 'Kalpurush',
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        category.description,
                        style: TextStyle(
                          fontSize: 14,
                          color: tokens.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (isViewed)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.successColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_rounded,
                                size: 14,
                                color: tokens.successColor,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                l10n.appGuideViewed,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: tokens.successColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                _buildDetailsSection(detail, tokens, l10n),
                const SizedBox(height: AppSpacing.xl),
                _buildHowToSection(detail, tokens, l10n),
                const SizedBox(height: AppSpacing.xl),
                _buildFaqSection(detail, tokens, l10n),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsSection(
    FeatureCategoryDetail detail,
    AppThemeTokens tokens,
    AppLocalizations l10n,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.appGuideTabDescription,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: tokens.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          detail.description,
          style: TextStyle(
            fontSize: 16,
            color: tokens.textPrimary,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildHowToSection(
    FeatureCategoryDetail detail,
    AppThemeTokens tokens,
    AppLocalizations l10n,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.appGuideTabDescription,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: tokens.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.appGuideWhatYouCanDo,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: tokens.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ...detail.capabilities.map(
          (cap) => Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  color: tokens.successColor,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    cap,
                    style: TextStyle(color: tokens.textSecondary, fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          l10n.appGuideWhereToFind,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: tokens.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: tokens.cardBackground,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(color: tokens.borderColor),
          ),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              for (int i = 0; i < detail.navigationFlow.length; i++) ...[
                if (i > 0)
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: tokens.textSecondary,
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.textMuted.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    detail.navigationFlow[i],
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          l10n.appGuideBriefSteps,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: tokens.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (int i = 0; i < detail.steps.length; i++) ...[
                if (i > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 20,
                      color: tokens.textSecondary,
                    ),
                  ),
                Container(
                  width: 80,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: tokens.cardBackground,
                    borderRadius: BorderRadius.circular(tokens.cardRadius),
                    border: Border.all(color: tokens.borderColor),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        detail.steps[i].icon ?? Icons.circle,
                        color: tokens.primaryAccent,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        detail.steps[i].title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xxl),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: tokens.primaryAccent.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(
              color: tokens.primaryAccent.withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: tokens.primaryAccent.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.play_circle_outline_rounded,
                  color: tokens.primaryAccent,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.appGuideWatchTutorial,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: tokens.textPrimary,
                      ),
                    ),
                    Text(
                      l10n.appGuideWatchTutorialDesc,
                      style: TextStyle(
                        fontSize: 12,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: tokens.primaryAccent),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFaqSection(
    FeatureCategoryDetail detail,
    AppThemeTokens tokens,
    AppLocalizations l10n,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.appGuideTabIfProblem,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: tokens.textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ...detail.faqs
            .map(
              (faq) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Theme(
                  data: Theme.of(
                    context,
                  ).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    title: Text(
                      faq.question,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: tokens.textPrimary,
                      ),
                    ),
                    iconColor: tokens.primaryAccent,
                    collapsedIconColor: tokens.textSecondary,
                    childrenPadding: const EdgeInsets.only(
                      left: AppSpacing.md,
                      right: AppSpacing.md,
                      bottom: AppSpacing.md,
                    ),
                    children: [
                      Text(
                        faq.answer,
                        style: TextStyle(
                          fontSize: 14,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
            .toList(),
      ],
    );
  }
}
