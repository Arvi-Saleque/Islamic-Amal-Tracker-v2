import 'package:flutter/material.dart';

import '../../../../prayer/domain/prayer_window_resolver.dart';
import '../../../../smart/data/smart_event_types.dart';
import '../../../../tracker/presentation/daily_amal/utils/daily_amal_l10n_helper.dart';
import '../../../../tracker/presentation/dhikr/utils/dhikr_l10n_helper.dart';
import '../../models/home_dashboard_data.dart';
import '../home_smart_action.dart';
import '../home_smart_context.dart';
import '../home_smart_rule.dart';
import '../smart_routine_slot_l10n_helper.dart';

class RoutineSlotIntelligenceRule extends HomeSmartRule {
  const RoutineSlotIntelligenceRule();

  @override
  String get id => 'routine_slot_intelligence';

  @override
  int get priority => 40; // After PostPrayerFollowUpRule (30)

  @override
  HomeSmartAction? evaluate(HomeSmartContext context) {
    final slots = _getCurrentSlots(context);
    if (slots.isEmpty) return null;

    for (final slot in slots) {
      final keywords = _keywordsForSlot(slot);
      
      final selectedAmal = _findMatchingAmal(context.incompleteAmalItems, keywords);
      final selectedDhikr = _findMatchingDhikr(context.incompleteDhikrItems, keywords);

      if (selectedAmal != null || selectedDhikr != null) {
        final l10n = context.l10n;
        final isAmal = selectedAmal != null;
        final itemName = isAmal 
            ? DailyAmalL10nHelper.localizeItemTitleWithL10n(l10n, selectedAmal.name) 
            : DhikrL10nHelper.localizeItemTitleWithL10n(l10n, selectedDhikr!.name);
        final isStarted = isAmal ? selectedAmal.isPartial : selectedDhikr!.completedCount > 0;
        final routineSlotLabel = SmartRoutineSlotL10nHelper.localizeSlot(l10n, slot);

        return HomeSmartAction(
          icon: isAmal ? Icons.check_box_outline_blank : Icons.track_changes_outlined,
          title: l10n.homeSmartRoutineSlotTitle(routineSlotLabel),
          subtitle: l10n.homeSmartRoutineSlotSubtitle(itemName),
          reason: l10n.homeSmartRoutineSlotReason,
          ctaLabel: isStarted ? l10n.homeSmartContinueAction : l10n.homeSmartStartAction,
          destination: isAmal ? HomeSmartActionDestination.amal : HomeSmartActionDestination.dhikr,
          recommendationType: isAmal ? SmartRecommendationType.genericAmal : SmartRecommendationType.genericDhikr,
          reasonCode: slot == SmartRoutineSlot.friday 
              ? SmartReasonCode.friday 
              : slot == SmartRoutineSlot.beforeSleep 
                  ? SmartReasonCode.beforeSleepWindow 
                  : SmartReasonCode.incompleteToday,
          targetType: isAmal ? SmartItemType.amal : SmartItemType.dhikr,
          targetId: isAmal ? selectedAmal.name : selectedDhikr!.name,
        );
      }
    }

    return null;
  }

  List<SmartRoutineSlot> _getCurrentSlots(HomeSmartContext context) {
    final slots = <SmartRoutineSlot>[];
    
    // Friday routine check
    if (context.today.weekday == DateTime.friday) {
      slots.add(SmartRoutineSlot.friday);
    }
    
    if (context.currentWindowType != null) {
      switch (context.currentWindowType!) {
        case PrayerWindowType.fajr:
        case PrayerWindowType.ishraq:
        case PrayerWindowType.chasht:
          slots.addAll([SmartRoutineSlot.morning, SmartRoutineSlot.afterFajr]);
          break;
        case PrayerWindowType.asr:
          slots.addAll([SmartRoutineSlot.afterAsr]);
          break;
        case PrayerWindowType.maghrib:
          slots.addAll([SmartRoutineSlot.afterMaghrib]);
          break;
        case PrayerWindowType.isha:
          slots.addAll([SmartRoutineSlot.beforeSleep, SmartRoutineSlot.afterIsha]);
          break;
        default:
          break;
      }
    } else {
      // Fallback based on hour if no prayer times / window is null
      final hour = context.now.hour;
      if (hour >= 4 && hour < 10) {
        slots.addAll([SmartRoutineSlot.morning, SmartRoutineSlot.afterFajr]);
      } else if (hour >= 15 && hour < 18) {
        slots.addAll([SmartRoutineSlot.afterAsr]);
      } else if (hour >= 18 && hour < 20) {
        slots.addAll([SmartRoutineSlot.afterMaghrib]);
      } else if (hour >= 20 || hour < 4) {
        slots.addAll([SmartRoutineSlot.beforeSleep, SmartRoutineSlot.afterIsha]);
      }
    }
    
    return slots;
  }

  List<String> _keywordsForSlot(SmartRoutineSlot slot) {
    switch (slot) {
      case SmartRoutineSlot.morning:
      case SmartRoutineSlot.afterFajr:
        return ['morning', 'fajr', 'am'];
      case SmartRoutineSlot.afterAsr:
        return ['afternoon', 'asr'];
      case SmartRoutineSlot.afterMaghrib:
        return ['evening', 'maghrib', 'pm'];
      case SmartRoutineSlot.beforeSleep:
      case SmartRoutineSlot.afterIsha:
        return ['sleep', 'isha', 'night'];
      case SmartRoutineSlot.friday:
        return ['friday', 'jumuah'];
      default:
        return [];
    }
  }

  HomeAmalItem? _findMatchingAmal(List<HomeAmalItem> items, List<String> keywords) {
    for (final item in items) {
      final nameLower = item.name.toLowerCase();
      final catLower = item.categoryName?.toLowerCase() ?? '';
      if (keywords.any((k) => nameLower.contains(k) || catLower.contains(k))) {
        return item;
      }
    }
    return null;
  }

  HomeDhikrItem? _findMatchingDhikr(List<HomeDhikrItem> items, List<String> keywords) {
    for (final item in items) {
      final nameLower = item.name.toLowerCase();
      if (keywords.any((k) => nameLower.contains(k))) {
        return item;
      }
    }
    return null;
  }

}
