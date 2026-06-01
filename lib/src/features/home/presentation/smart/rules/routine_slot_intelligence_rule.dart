import 'package:flutter/material.dart';

import '../../../../smart/data/smart_event_types.dart';
import '../../../../tracker/presentation/daily_amal/utils/daily_amal_l10n_helper.dart';
import '../../../../tracker/presentation/dhikr/utils/dhikr_l10n_helper.dart';
import '../../models/home_dashboard_data.dart';
import '../home_smart_action.dart';
import '../home_smart_context.dart';
import '../home_smart_rule.dart';
import '../smart_routine_slot_matcher.dart';

class RoutineSlotIntelligenceRule extends HomeSmartRule {
  const RoutineSlotIntelligenceRule();

  @override
  String get id => 'routine_slot_intelligence';

  @override
  int get priority => 40; // After PostPrayerFollowUpRule (30)

  @override
  HomeSmartAction? evaluate(HomeSmartContext context) {
    final slots = SmartRoutineSlotMatcher.getCurrentRoutineSlots(context);
    if (slots.isEmpty) return null;

    for (final slot in slots) {
      final selectedAmal = _findMatchingAmal(
        context.pendingAmalCandidates,
        slot,
      );
      final selectedDhikr = _findMatchingDhikr(
        context.pendingDhikrCandidates,
        slot,
      );

      if (selectedAmal != null || selectedDhikr != null) {
        final l10n = context.l10n;
        final isAmal = selectedAmal != null;
        final itemName = isAmal
            ? DailyAmalL10nHelper.localizeItemTitleWithL10n(
                l10n,
                selectedAmal.name,
              )
            : DhikrL10nHelper.localizeItemTitleWithL10n(
                l10n,
                selectedDhikr!.name,
              );
        final isStarted = isAmal
            ? selectedAmal.isPartial
            : selectedDhikr!.completedCount > 0;
        final routineSlotLabel = SmartRoutineSlotMatcher.getRoutineSlotLabel(
          l10n,
          slot,
        );

        return HomeSmartAction(
          icon: isAmal
              ? Icons.check_box_outline_blank
              : Icons.track_changes_outlined,
          title: l10n.homeSmartRoutineSlotTitle(routineSlotLabel),
          subtitle: l10n.homeSmartRoutineSlotSubtitle(itemName),
          reason: l10n.homeSmartRoutineSlotReason,
          ctaLabel: isStarted
              ? l10n.homeSmartContinueAction
              : l10n.homeSmartStartAction,
          destination: isAmal
              ? HomeSmartActionDestination.amal
              : HomeSmartActionDestination.dhikr,
          recommendationType: isAmal
              ? SmartRecommendationType.genericAmal
              : SmartRecommendationType.genericDhikr,
          reasonCode: slot == SmartRoutineSlot.friday
              ? SmartReasonCode.friday
              : slot == SmartRoutineSlot.beforeSleep
              ? SmartReasonCode.beforeSleepWindow
              : SmartReasonCode.incompleteToday,
          targetType: isAmal ? SmartItemType.amal : SmartItemType.dhikr,
          targetId: isAmal ? selectedAmal.id : selectedDhikr!.id,
          targetTitleSnapshot: itemName,
        );
      }
    }

    return null;
  }

  HomeAmalItem? _findMatchingAmal(
    List<HomeAmalItem> items,
    SmartRoutineSlot slot,
  ) {
    for (final item in items) {
      if (SmartRoutineSlotMatcher.doesAmalMatchSlot(item, slot)) return item;
    }
    return null;
  }

  HomeDhikrItem? _findMatchingDhikr(
    List<HomeDhikrItem> items,
    SmartRoutineSlot slot,
  ) {
    for (final item in items) {
      if (SmartRoutineSlotMatcher.doesDhikrMatchSlot(item, slot)) return item;
    }
    return null;
  }
}
