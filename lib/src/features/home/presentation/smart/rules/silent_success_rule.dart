import 'package:flutter/material.dart';

import '../../../../../core/database/database_enums.dart';
import '../../models/home_dashboard_data.dart';
import '../home_smart_action.dart';
import '../home_smart_context.dart';
import '../home_smart_rule.dart';
import '../../../../smart/data/smart_event_types.dart';

class SilentSuccessRule extends HomeSmartRule {
  const SilentSuccessRule();

  @override
  String get id => 'silent_success';

  @override
  int get priority => 90;

  @override
  HomeSmartAction? evaluate(HomeSmartContext context) {
    if (context.prayer == null || context.amal == null || context.dhikr == null) {
      return null;
    }

    final allPrayersDone = _isPrayerSummaryComplete(context.prayer!);
    
    // Check if there are absolutely no pending items for Amal and Dhikr
    final allAmalAndDhikrDone = context.pendingTotalCount == 0;

    if (allPrayersDone && allAmalAndDhikrDone) {
      final l10n = context.l10n;
      return HomeSmartAction(
        icon: Icons.workspace_premium_outlined,
        title: l10n.homeSmartSilentSuccessTitle,
        subtitle: l10n.homeSmartSilentSuccessSubtitle,
        reason: l10n.homeSmartSilentSuccessReason,
        ctaLabel: l10n.homeSmartViewProgressAction,
        destination: HomeSmartActionDestination.stats,
        recommendationType: SmartRecommendationType.statsProgress,
        reasonCode: SmartReasonCode.incompleteToday, // or something like completedToday if available
        targetType: SmartItemType.stats,
      );
    }

    return null;
  }

  bool _isPrayerSummaryComplete(HomePrayerSummary prayer) {
    if (prayer.prayers.length < prayer.total) return false;
    for (final item in prayer.prayers) {
      // Current system treats missed or notMarked as incomplete.
      if (item.status == FardStatus.notMarked ||
          item.status == FardStatus.missed) {
        return false;
      }
    }
    return true;
  }
}
