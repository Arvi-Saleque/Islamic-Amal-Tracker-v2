import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../application/app_guide_providers.dart';
import 'tabs/feature_guide_tab.dart';
import 'tabs/tutorials_tab.dart';

class AppGuideScreen extends ConsumerStatefulWidget {
  const AppGuideScreen({super.key});

  @override
  ConsumerState<AppGuideScreen> createState() => _AppGuideScreenState();
}

class _AppGuideScreenState extends ConsumerState<AppGuideScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final progress = ref.watch(featureProgressProvider);
    final viewedCount = ref.watch(viewedFeaturesProvider).value?.length ?? 0;
    final totalCount = ref.watch(featureCategoriesProvider).length;

    return PremiumPageScaffold(
      header: PremiumScreenHeader(
        title: 'অ্যাপ গাইড',
        subtitle: 'অ্যাপের ব্যবহার শিখুন',
        icon: Icons.help_outline_rounded,
        accent: tokens.primaryAccent,
      ),
      children: [
        _buildTabBar(tokens),
        const SizedBox(height: AppSpacing.md),
        
        // This takes up the remaining space. We need a constrained box or expand.
        // Since PremiumPageScaffold expects a list of slivers/widgets inside a SingleChildScrollView,
        // we might need to be careful with TabBarView.
        // Usually, PremiumPageScaffold is a scroll view. Putting a TabBarView inside a scroll view 
        // without a fixed height causes unbounded height errors.
        // We will manage it by rendering the selected tab's content directly instead of using TabBarView,
        // OR we can make it a specific height. Let's use an AnimatedSwitcher for the tab content.
        AnimatedBuilder(
          animation: _tabController,
          builder: (context, _) {
            if (_tabController.index == 0) {
              return FeatureGuideTab(
                progress: progress,
                viewedCount: viewedCount,
                totalCount: totalCount,
                searchController: _searchController,
              );
            } else {
              return const TutorialsTab();
            }
          },
        ),
      ],
    );
  }

  Widget _buildTabBar(AppThemeTokens tokens) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          borderRadius: BorderRadius.circular(tokens.cardRadius - 1), // slightly smaller to fit inside border
          color: tokens.primaryAccent.withValues(alpha: 0.1),
          border: Border.all(color: tokens.primaryAccent, width: 1.5),
        ),
        labelColor: tokens.primaryAccent,
        unselectedLabelColor: tokens.textSecondary,
        labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'Kalpurush'),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal, fontFamily: 'Kalpurush'),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        tabs: const [
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.menu_book_rounded, size: 18),
                SizedBox(width: 8),
                Text('ফিচার গাইড'),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.play_circle_outline_rounded, size: 18),
                SizedBox(width: 8),
                Text('টিউটোরিয়াল'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
