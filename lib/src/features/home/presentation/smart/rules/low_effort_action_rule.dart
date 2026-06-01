import 'package:flutter/material.dart';

import '../../../../tracker/presentation/daily_amal/utils/daily_amal_l10n_helper.dart';
import '../../../../tracker/presentation/dhikr/utils/dhikr_l10n_helper.dart';
import '../../models/home_dashboard_data.dart';
import '../home_smart_action.dart';
import '../home_smart_context.dart';
import '../home_smart_rule.dart';
import '../../../../smart/data/smart_event_types.dart';

class LowEffortActionRule extends HomeSmartRule {
  const LowEffortActionRule();

  @override
  String get id => 'low_effort_action';

  @override
  int get priority => 70; // Low priority fallback

  @override
  HomeSmartAction? evaluate(HomeSmartContext context) {
    if (context.pendingTotalCount <= 1) {
      return null;
    }

    final dhikr = _findEasiestDhikr(context.pendingDhikrCandidates);
    final amal = context.pendingAmalCandidates.isNotEmpty
        ? context.pendingAmalCandidates.first
        : null;

    if (dhikr == null && amal == null) {
      return null;
    }

    // Determine which is lower effort
    // We consider Dhikr inherently lower effort if its remaining count is small
    bool preferDhikr = dhikr != null;
    if (dhikr != null && amal != null) {
      final remaining = _remainingCount(dhikr);
      // If it's a huge Dhikr list, an Amal might be considered easier, but generally Dhikr < 100 is very easy
      preferDhikr = remaining < 100;
    }

    final isAmal = !preferDhikr && amal != null;
    // Safety fallback if logic above fails
    final actualAmal = isAmal ? amal : null;
    final actualDhikr = !isAmal ? dhikr : null;

    if (actualAmal == null && actualDhikr == null) return null;

    final l10n = context.l10n;
    final itemName = isAmal
        ? DailyAmalL10nHelper.localizeItemTitleWithL10n(l10n, actualAmal!.name)
        : DhikrL10nHelper.localizeItemTitleWithL10n(l10n, actualDhikr!.name);

    // LowEffortAction implies starting something easy
    return HomeSmartAction(
      icon: Icons
          .bolt_rounded, // Using a lightning bolt to indicate quick/easy action
      title: l10n.homeSmartLowEffortTitle,
      subtitle: l10n.homeSmartLowEffortSubtitle(itemName),
      reason: l10n.homeSmartLowEffortReason,
      ctaLabel: l10n.homeSmartStartAction,
      destination: isAmal
          ? HomeSmartActionDestination.amal
          : HomeSmartActionDestination.dhikr,
      recommendationType: isAmal
          ? SmartRecommendationType.genericAmal
          : SmartRecommendationType.genericDhikr,
      reasonCode: SmartReasonCode.incompleteToday,
      targetType: isAmal ? SmartItemType.amal : SmartItemType.dhikr,
      targetId: isAmal ? actualAmal!.id : actualDhikr!.id,
      targetTitleSnapshot: itemName,
    );
  }

  HomeDhikrItem? _findEasiestDhikr(List<HomeDhikrItem> items) {
    if (items.isEmpty) return null;
    HomeDhikrItem easiest = items.first;
    int minDiff = _remainingCount(easiest);

    for (final item in items) {
      final diff = _remainingCount(item);
      if (diff < minDiff) {
        minDiff = diff;
        easiest = item;
      }
    }
    return easiest;
  }

  int _remainingCount(HomeDhikrItem item) {
    return item.targetCount > 0
        ? (item.targetCount - item.completedCount)
        : 1000;
  }
}
