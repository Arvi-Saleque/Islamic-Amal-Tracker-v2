import 'package:flutter/material.dart';

import '../../../../tracker/presentation/daily_amal/utils/daily_amal_l10n_helper.dart';
import '../../../../tracker/presentation/dhikr/utils/dhikr_l10n_helper.dart';
import '../home_smart_action.dart';
import '../home_smart_context.dart';
import '../home_smart_rule.dart';
import '../../../../smart/data/smart_event_types.dart';

class AdaptivePriorityRule extends HomeSmartRule {
  const AdaptivePriorityRule();

  @override
  String get id => 'adaptive_priority';

  @override
  int get priority => 80; // Final fallback before SilentSuccessRule

  @override
  HomeSmartAction? evaluate(HomeSmartContext context) {
    if (context.pendingTotalCount == 0) {
      return null;
    }

    final amal = context.amal;
    final dhikr = context.dhikr;

    if (amal == null || dhikr == null) return null;

    final amalProgress = amal.progress;
    final dhikrProgress = dhikr.progress;

    HomeSmartActionDestination? destination;
    String? itemName;
    bool isAmalPreferred =
        amalProgress <= dhikrProgress &&
        context.pendingAmalCandidates.isNotEmpty;

    if (isAmalPreferred) {
      final pendingAmal = context.pendingAmalCandidates.first;
      itemName = DailyAmalL10nHelper.localizeItemTitleWithL10n(
        context.l10n,
        pendingAmal.name,
      );
      destination = HomeSmartActionDestination.amal;
    } else if (context.pendingDhikrCandidates.isNotEmpty) {
      final pendingDhikr = context.pendingDhikrCandidates.first;
      itemName = DhikrL10nHelper.localizeItemTitleWithL10n(
        context.l10n,
        pendingDhikr.name,
      );
      destination = HomeSmartActionDestination.dhikr;
    } else if (context.pendingAmalCandidates.isNotEmpty) {
      // Fallback if Amal wasn't preferred but Dhikr is empty
      final pendingAmal = context.pendingAmalCandidates.first;
      itemName = DailyAmalL10nHelper.localizeItemTitleWithL10n(
        context.l10n,
        pendingAmal.name,
      );
      destination = HomeSmartActionDestination.amal;
    }

    if (itemName == null || destination == null) return null;

    final l10n = context.l10n;
    return HomeSmartAction(
      icon: destination == HomeSmartActionDestination.amal
          ? Icons.checklist_rounded
          : Icons.track_changes_outlined,
      title: l10n.homeSmartAdaptiveTitle,
      subtitle: l10n.homeSmartAdaptiveSubtitle(itemName),
      reason: l10n.homeSmartAdaptiveReason,
      ctaLabel: l10n.homeSmartContinueAction,
      destination: destination,
      recommendationType: destination == HomeSmartActionDestination.amal
          ? SmartRecommendationType.genericAmal
          : SmartRecommendationType.genericDhikr,
      reasonCode: SmartReasonCode.incompleteToday,
      targetType: destination == HomeSmartActionDestination.amal
          ? SmartItemType.amal
          : SmartItemType.dhikr,
      targetId: _getRawName(context, destination, itemName),
      targetTitleSnapshot: itemName,
    );
  }

  String _getRawName(
    HomeSmartContext context,
    HomeSmartActionDestination dest,
    String localizedName,
  ) {
    if (dest == HomeSmartActionDestination.amal) {
      return context.pendingAmalCandidates.first.name;
    } else {
      return context.pendingDhikrCandidates.first.name;
    }
  }
}
