import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../application/app_guide_providers.dart';
import '../data/app_guide_repository.dart';
import 'app_guide_showcase.dart';
import 'tabs/feature_guide_tab.dart';
import 'tabs/tutorials_tab.dart';
import 'widgets/web_guide_card.dart';

enum _AppGuideTab { featureGuide, tutorials }

class AppGuideScreen extends ConsumerStatefulWidget {
  const AppGuideScreen({super.key});

  @override
  ConsumerState<AppGuideScreen> createState() => _AppGuideScreenState();
}

class _AppGuideScreenState extends ConsumerState<AppGuideScreen> {
  final TextEditingController _searchController = TextEditingController();
  _AppGuideTab _selectedTab = _AppGuideTab.featureGuide;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _handleShowcaseStart();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _selectTab(_AppGuideTab tab) {
    if (!mounted || _selectedTab == tab) return;
    setState(() => _selectedTab = tab);
  }

  void _handleShowcaseStart() {
    if (!mounted) return;

    final tourController = ref.read(showcaseTourControllerProvider);
    final pendingReplay = ref.read(pendingShowcaseReplayProvider);
    final config = AppGuideShowcase.config(context);

    if (pendingReplay == ShowcaseTourId.appGuide) {
      ref.read(pendingShowcaseReplayProvider.notifier).queueReplay(null);
      tourController.startTour(context, config, force: true);
    } else {
      tourController.startTourIfNeeded(context, config);
    }
  }

  Widget _buildTabButton({
    required BuildContext context,
    required AppThemeTokens tokens,
    required _AppGuideTab tab,
    required AppGuideShowcaseTargetId targetId,
    required String label,
    required IconData icon,
    VoidCallback? onShowcaseNext,
  }) {
    final selected = _selectedTab == tab;
    final config = AppGuideShowcase.config(context);

    return Expanded(
      child: AppGuideShowcase.buildTarget(
        config: config,
        targetId: targetId,
        onNext: onShowcaseNext,
        deferNavigationUntilNextFrame: onShowcaseNext != null,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: ValueKey<String>('app-guide-tab-${tab.name}'),
            onTap: () => _selectTab(tab),
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: selected
                    ? tokens.primaryAccent.withValues(alpha: 0.14)
                    : tokens.cardBackground,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: selected
                      ? tokens.primaryAccent.withValues(alpha: 0.45)
                      : tokens.borderColor,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: selected
                        ? tokens.primaryAccent
                        : tokens.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: selected
                            ? tokens.primaryAccent
                            : tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ShowcaseTourId?>(pendingShowcaseReplayProvider, (
      previous,
      next,
    ) {
      if (next != ShowcaseTourId.appGuide) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _selectTab(_AppGuideTab.featureGuide);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _handleShowcaseStart();
        });
      });
    });

    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final viewedFeatures =
        ref.watch(viewedFeaturesProvider).value ?? const <String>{};
    final totalCount = ref
        .watch(appGuideRepositoryProvider)
        .getFeatureCategories(l10n, context.tokens)
        .length;
    final viewedCount = viewedFeatures.length;
    final progress = totalCount == 0
        ? 0.0
        : (viewedCount / totalCount).clamp(0.0, 1.0);

    return PremiumPageScaffold(
      header: PremiumScreenHeader(
        title: l10n.settingsAppGuideTitle,
        subtitle: l10n.settingsAppGuideSubtitle,
        icon: Icons.help_outline_rounded,
        accent: tokens.primaryAccent,
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
          style: IconButton.styleFrom(
            backgroundColor: tokens.cardBackgroundSoft,
            foregroundColor: tokens.textPrimary,
          ),
        ),
      ),
      children: [
        // The full guide on the website (pictures, PDF).
        const Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: WebGuideCard(),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(
            children: [
              _buildTabButton(
                context: context,
                tokens: tokens,
                tab: _AppGuideTab.featureGuide,
                targetId: AppGuideShowcaseTargetId.tabFeatureGuide,
                label: l10n.appGuideTabFeatureGuide,
                icon: Icons.auto_stories_rounded,
              ),
              const SizedBox(width: AppSpacing.sm),
              _buildTabButton(
                context: context,
                tokens: tokens,
                tab: _AppGuideTab.tutorials,
                targetId: AppGuideShowcaseTargetId.tabTutorials,
                label: l10n.appGuideTabTutorials,
                icon: Icons.play_circle_outline_rounded,
                onShowcaseNext: () => _selectTab(_AppGuideTab.tutorials),
              ),
            ],
          ),
        ),
        if (_selectedTab == _AppGuideTab.featureGuide)
          FeatureGuideTab(
            progress: progress,
            viewedCount: viewedCount,
            totalCount: totalCount,
            searchController: _searchController,
          )
        else
          TutorialsTab(
            onPreviousTab: () => _selectTab(_AppGuideTab.featureGuide),
          ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }
}
