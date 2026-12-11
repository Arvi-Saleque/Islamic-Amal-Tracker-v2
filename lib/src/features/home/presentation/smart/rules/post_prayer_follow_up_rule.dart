import 'package:flutter/material.dart';

import '../../../../../core/utils/prayer_name_localizer.dart';
import '../../../../prayer/domain/prayer_window_resolver.dart';
import '../../../../tracker/presentation/daily_amal/utils/daily_amal_l10n_helper.dart';
import '../../../../tracker/presentation/dhikr/utils/dhikr_l10n_helper.dart';
import '../../models/home_dashboard_data.dart';
import '../home_smart_action.dart';
import '../home_smart_config.dart';
import '../home_smart_context.dart';
import '../home_smart_rule.dart';
import '../smart_routine_slot_matcher.dart';
import '../../../../smart/data/smart_event_types.dart';

class PostPrayerFollowUpRule extends HomeSmartRule {
  const PostPrayerFollowUpRule();

  @override
  String get id => 'post_prayer_follow_up';

  @override
  int get priority => 30; // Between Window Routine (20) and Routine Slot Intelligence (40)

  @override
  HomeSmartAction? evaluate(HomeSmartContext context) {
    if (!context.prayerTimesAvailable) return null;

    final recentlyCompleted = context.recentlyCompletedPrayer;
    if (recentlyCompleted == null || recentlyCompleted.completedAt == null) {
      return null;
    }

    final diff = context.now.difference(recentlyCompleted.completedAt!);
    if (diff >
        const Duration(minutes: HomeSmartConfig.postPrayerFollowUpMinutes)) {
      return null;
    }

    // Determine target slots to look for based on completed prayer
    final targetSlots = <SmartRoutineSlot>[];
    switch (recentlyCompleted.type) {
      case HomePrayerType.fajr:
        targetSlots.addAll([SmartRoutineSlot.afterFajr]);
        break;
      case HomePrayerType.asr:
        targetSlots.addAll([SmartRoutineSlot.afterAsr]);
        break;
      case HomePrayerType.maghrib:
        targetSlots.addAll([SmartRoutineSlot.afterMaghrib]);
        break;
      case HomePrayerType.isha:
        targetSlots.addAll([
          SmartRoutineSlot.afterIsha,
          SmartRoutineSlot.beforeSleep,
        ]);
        break;
      default:
        break;
    }

    HomeAmalItem? selectedAmal;
    HomeDhikrItem? selectedDhikr;

    for (final slot in targetSlots) {
      selectedAmal ??= _findMatchingAmal(context.pendingAmalCandidates, slot);
      selectedDhikr ??= _findMatchingDhikr(
        context.pendingDhikrCandidates,
        slot,
      );
      if (selectedAmal != null || selectedDhikr != null) {
        break;
      }
    }

    if (selectedAmal == null && selectedDhikr == null) return null;

    final l10n = context.l10n;
    final isAmal = selectedAmal != null;
    final itemName = isAmal
        ? DailyAmalL10nHelper.localizeItemTitleWithL10n(l10n, selectedAmal.name)
        : DhikrL10nHelper.localizeItemTitleWithL10n(l10n, selectedDhikr!.name);
    final isStarted = isAmal
        ? selectedAmal.isPartial
        : selectedDhikr!.completedCount > 0;

    final windowType = _windowTypeFromFard(recentlyCompleted.type);
    final prayerName = windowType != null
        ? PrayerNameLocalizer.localizeWindowTypeWithL10n(
            l10n,
            windowType,
            jumuah: context.jumuahToday,
          )
        : recentlyCompleted.type.name;

    return HomeSmartAction(
      icon: isAmal
          ? Icons.check_box_outline_blank
          : Icons.track_changes_outlined,
      title: l10n.homeSmartPostPrayerTitle,
      subtitle: l10n.homeSmartPostPrayerSubtitle(itemName),
      reason: l10n.homeSmartPostPrayerReason(prayerName),
      ctaLabel: isStarted
          ? l10n.homeSmartContinueAction
          : l10n.homeSmartStartAction,
      destination: isAmal
          ? HomeSmartActionDestination.amal
          : HomeSmartActionDestination.dhikr,
      recommendationType: isAmal
          ? SmartRecommendationType.genericAmal
          : SmartRecommendationType.postPrayerDhikr,
      reasonCode: SmartReasonCode.afterPrayer,
      targetType: isAmal ? SmartItemType.amal : SmartItemType.dhikr,
      targetId: isAmal ? selectedAmal.id : selectedDhikr!.id,
      targetTitleSnapshot: itemName,
    );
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

  PrayerWindowType? _windowTypeFromFard(HomePrayerType type) {
    switch (type) {
      case HomePrayerType.fajr:
        return PrayerWindowType.fajr;
      case HomePrayerType.dhuhr:
        return PrayerWindowType.dhuhr;
      case HomePrayerType.asr:
        return PrayerWindowType.asr;
      case HomePrayerType.maghrib:
        return PrayerWindowType.maghrib;
      case HomePrayerType.isha:
        return PrayerWindowType.isha;
      case HomePrayerType.jumuah:
        return PrayerWindowType.dhuhr;
    }
  }
}
