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
import '../../settings/presentation/widgets/replay_onboarding_card.dart';

class AppGuideScreen extends ConsumerStatefulWidget {
  const AppGuideScreen({super.key});

  @override
  ConsumerState<AppGuideScreen> createState() => _AppGuideScreenState();
}

class _AppGuideScreenState extends ConsumerState<AppGuideScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  bool _showcaseStarted = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tryStartShowcase();
    });
  }

  void _tryStartShowcase() {
    if (_showcaseStarted || !mounted) return;
    if (AppGuideShowcase.tabFeatureGuideKey.currentContext == null ||
        AppGuideShowcase.searchBarKey.currentContext == null ||
        AppGuideShowcase.progressSummaryKey.currentContext == null ||
        AppGuideShowcase.tabTutorialsKey.currentContext == null ||
        AppGuideShowcase.interactiveReplayKey.currentContext == null ||
        AppGuideShowcase.videoTutorialKey.currentContext == null) {
      return;
    }
    _showcaseStarted = true;

    final tourController = ref.read(showcaseTourControllerProvider);
    final pendingReplay = ref.read(pendingShowcaseReplayProvider);
    final config = AppGuideShowcase.config(context);

    if (pendingReplay == ShowcaseTourId.appGuide) {
      ref.read(pendingShowcaseReplayProvider.notifier).queueReplay(null);
      _tabController.index = 0;
      tourController.startTour(context, config, force: true);
    } else {
      tourController.startTourIfNeeded(context, config);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final progress = ref.watch(featureProgressProvider);
    final viewedCount = ref.watch(viewedFeaturesProvider).value?.length ?? 0;

    // Pass l10n to repository to get count
    final totalCount = ref
        .watch(appGuideRepositoryProvider)
        .getFeatureCategories(l10n)
        .length;

    // Check showcase readiness after build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tryStartShowcase();
    });

    final tourConfig = AppGuideShowcase.config(context);

    return PremiumPageScaffold(
      header: PremiumScreenHeader(
        title: l10n.settingsAppGuideTitle,
        subtitle: l10n.settingsAppGuideSubtitle,
        icon: Icons.help_outline_rounded,
        accent: tokens.primaryAccent,
      ),
      children: [
        _buildTabBar(tokens, l10n, tourConfig),
        const SizedBox(height: AppSpacing.md),

        AnimatedBuilder(
          animation: _tabController,
          builder: (context, _) {
            return IndexedStack(
              index: _tabController.index,
              children: [
                FeatureGuideTab(
                  progress: progress,
                  viewedCount: viewedCount,
                  totalCount: totalCount,
                  searchController: _searchController,
                ),
                TutorialsTab(
                  onPreviousTab: () {
                    _tabController.index = 0;
                  },
                ),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: ReplayOnboardingCard(),
        ),
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }

  Widget _buildTabBar(
    AppThemeTokens tokens,
    AppLocalizations l10n,
    dynamic tourConfig,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor),
      ),
      child: TabBar(
        controller: _tabController,
        onTap: (index) {
          setState(() {});
        },
        indicator: BoxDecoration(
          borderRadius: BorderRadius.circular(tokens.cardRadius - 1),
          color: tokens.primaryAccent.withValues(alpha: 0.1),
          border: Border.all(color: tokens.primaryAccent, width: 1.5),
        ),
        labelColor: tokens.primaryAccent,
        unselectedLabelColor: tokens.textSecondary,
        labelStyle: const TextStyle(
          fontWeight: FontWeight.bold,
          fontFamily: 'Kalpurush',
        ),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.normal,
          fontFamily: 'Kalpurush',
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        tabs: [
          AppGuideShowcase.buildTarget(
            config: tourConfig,
            targetId: AppGuideShowcaseTargetId.tabFeatureGuide,
            child: Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.menu_book_rounded, size: 18),
                  const SizedBox(width: 8),
                  Text(l10n.appGuideTabFeatureGuide),
                ],
              ),
            ),
          ),
          AppGuideShowcase.buildTarget(
            config: tourConfig,
            targetId: AppGuideShowcaseTargetId.tabTutorials,
            onNext: () {
              _tabController.index = 1;
            },
            child: Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.play_circle_outline_rounded, size: 18),
                  const SizedBox(width: 8),
                  Text(l10n.appGuideTabTutorials),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
