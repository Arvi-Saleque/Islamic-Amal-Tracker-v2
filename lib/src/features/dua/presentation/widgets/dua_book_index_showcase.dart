import 'package:flutter/widgets.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/onboarding/domain/showcase_tour_config.dart';
import '../../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../../core/onboarding/domain/showcase_tour_step.dart';
import '../../../../core/onboarding/presentation/iam_showcase_target.dart';

class DuaBookIndexShowcase {
  static final GlobalKey headerKey = GlobalKey(debugLabel: 'duaBookHeader');
  static final GlobalKey favoriteProgressKey = GlobalKey(
    debugLabel: 'duaBookFavoriteProgress',
  );
  static final GlobalKey searchKey = GlobalKey(debugLabel: 'duaBookSearch');
  static final GlobalKey searchScopeKey = GlobalKey(
    debugLabel: 'duaBookSearchScope',
  );
  static final GlobalKey quranicSurahFilterKey = GlobalKey(
    debugLabel: 'duaBookSurahFilter',
  );
  static final GlobalKey quranicCategoryFilterKey = GlobalKey(
    debugLabel: 'duaBookCategoryFilter',
  );
  static final GlobalKey expandableSectionKey = GlobalKey(
    debugLabel: 'duaBookExpandableSection',
  );
  static final GlobalKey duaItemKey = GlobalKey(debugLabel: 'duaBookItem');

  static ShowcaseTourConfig config(
    BuildContext context, {
    bool isQuranicBook = true,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final steps = <ShowcaseTourStep>[
      ShowcaseTourStep(
        key: headerKey,
        title: l10n.showcaseDuaBookHeaderTitle,
        description: l10n.showcaseDuaBookHeaderDesc,
      ),
      ShowcaseTourStep(
        key: favoriteProgressKey,
        title: l10n.showcaseDuaBookProgressTitle,
        description: l10n.showcaseDuaBookProgressDesc,
      ),
      ShowcaseTourStep(
        key: searchKey,
        title: l10n.showcaseDuaBookSearchTitle,
        description: l10n.showcaseDuaBookSearchDesc,
      ),
      ShowcaseTourStep(
        key: searchScopeKey,
        title: l10n.showcaseDuaBookSearchScopeTitle,
        description: l10n.showcaseDuaBookSearchScopeDesc,
      ),
    ];

    if (isQuranicBook) {
      steps.add(
        ShowcaseTourStep(
          key: quranicSurahFilterKey,
          title: l10n.showcaseDuaBookSurahFilterTitle,
          description: l10n.showcaseDuaBookSurahFilterDesc,
        ),
      );
      steps.add(
        ShowcaseTourStep(
          key: quranicCategoryFilterKey,
          title: l10n.showcaseDuaBookCategoryFilterTitle,
          description: l10n.showcaseDuaBookCategoryFilterDesc,
        ),
      );
    }

    steps.add(
      ShowcaseTourStep(
        key: expandableSectionKey,
        title: l10n.showcaseDuaBookExpandableTitle,
        description: l10n.showcaseDuaBookExpandableDesc,
      ),
    );
    steps.add(
      ShowcaseTourStep(
        key: duaItemKey,
        title: l10n.showcaseDuaBookItemTitle,
        description: l10n.showcaseDuaBookItemDesc,
      ),
    );

    return ShowcaseTourConfig(
      tourId: ShowcaseTourId.duaBookIndex,
      steps: steps,
    );
  }

  static Widget _buildTarget(
    BuildContext context, {
    required GlobalKey key,
    required Widget child,
    bool isQuranicBook = true,
    BorderRadius? borderRadius,
  }) {
    final tourConfig = config(context, isQuranicBook: isQuranicBook);
    final index = tourConfig.steps.indexWhere((s) => s.key == key);
    if (index == -1) return child;

    final step = tourConfig.steps[index];
    return IamShowcaseTarget(
      showcaseKey: step.key,
      tourId: tourConfig.tourId,
      title: step.title,
      description: step.description,
      stepIndex: index + 1,
      totalSteps: tourConfig.steps.length,
      targetBorderRadius: borderRadius,
      child: child,
    );
  }

  static Widget buildHeaderTarget({
    required BuildContext context,
    required Widget child,
    bool isQuranicBook = true,
  }) {
    return _buildTarget(
      context,
      key: headerKey,
      child: child,
      isQuranicBook: isQuranicBook,
      borderRadius: BorderRadius.circular(24),
    );
  }

  static Widget buildFavoriteProgressTarget({
    required BuildContext context,
    required Widget child,
    bool isQuranicBook = true,
  }) {
    return _buildTarget(
      context,
      key: favoriteProgressKey,
      child: child,
      isQuranicBook: isQuranicBook,
      borderRadius: BorderRadius.circular(10),
    );
  }

  static Widget buildSearchTarget({
    required BuildContext context,
    required Widget child,
    bool isQuranicBook = true,
  }) {
    return _buildTarget(
      context,
      key: searchKey,
      child: child,
      isQuranicBook: isQuranicBook,
      borderRadius: BorderRadius.circular(16),
    );
  }

  static Widget buildSearchScopeTarget({
    required BuildContext context,
    required Widget child,
    bool isQuranicBook = true,
  }) {
    return _buildTarget(
      context,
      key: searchScopeKey,
      child: child,
      isQuranicBook: isQuranicBook,
      borderRadius: BorderRadius.circular(18),
    );
  }

  static Widget buildSurahFilterTarget({
    required BuildContext context,
    required Widget child,
    bool isQuranicBook = true,
  }) {
    return _buildTarget(
      context,
      key: quranicSurahFilterKey,
      child: child,
      isQuranicBook: isQuranicBook,
      borderRadius: BorderRadius.circular(12),
    );
  }

  static Widget buildCategoryFilterTarget({
    required BuildContext context,
    required Widget child,
    bool isQuranicBook = true,
  }) {
    return _buildTarget(
      context,
      key: quranicCategoryFilterKey,
      child: child,
      isQuranicBook: isQuranicBook,
      borderRadius: BorderRadius.circular(12),
    );
  }

  static Widget buildExpandableSectionTarget({
    required BuildContext context,
    required Widget child,
    bool isQuranicBook = true,
  }) {
    return _buildTarget(
      context,
      key: expandableSectionKey,
      child: child,
      isQuranicBook: isQuranicBook,
      borderRadius: BorderRadius.circular(16),
    );
  }

  static Widget buildDuaItemTarget({
    required BuildContext context,
    required Widget child,
    bool isQuranicBook = true,
  }) {
    return _buildTarget(
      context,
      key: duaItemKey,
      child: child,
      isQuranicBook: isQuranicBook,
      borderRadius: BorderRadius.circular(12),
    );
  }
}
