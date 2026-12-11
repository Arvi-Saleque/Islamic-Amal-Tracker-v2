import 'package:flutter/material.dart';

import '../../../../../core/database/database_enums.dart';
import '../../../../../core/utils/prayer_name_localizer.dart';
import '../../../../prayer/domain/prayer_window_resolver.dart';
import '../../../../tracker/presentation/daily_amal/utils/daily_amal_l10n_helper.dart';
import '../../../../tracker/presentation/dhikr/utils/dhikr_l10n_helper.dart';
import '../../models/home_dashboard_data.dart';
import '../home_smart_action.dart';
import '../home_smart_config.dart';
import '../home_smart_context.dart';
import '../home_smart_rule.dart';
import '../../../../smart/data/smart_event_types.dart';

class DayEndingCompletionRule extends HomeSmartRule {
  const DayEndingCompletionRule();

  @override
  String get id => 'day_ending_completion';

  @override
  int get priority => 60; // Runs after window/routine rules

  @override
  HomeSmartAction? evaluate(HomeSmartContext context) {
    // Check if we are in the day-ending window
    final isAfterIsha = context.currentWindowType == PrayerWindowType.isha;
    final isLateNight =
        context.now.hour >= HomeSmartConfig.dayEndingWindowStartHour;

    if (!isAfterIsha && !isLateNight) {
      return null;
    }

    final l10n = context.l10n;
    String? itemName;
    HomeSmartActionDestination? destination;
    SmartRecommendationType? recommendationType;
    SmartReasonCode? reasonCode;
    SmartItemType? targetType;
    String? targetId;

    // 1. Check for unprayed prayers (excluding Jumuah/current if handled)
    final missingPrayer = _findMissingPrayer(context);
    if (missingPrayer != null) {
      final windowType = _windowTypeFromFard(missingPrayer.type);
      final localizedPrayer = windowType != null
          ? PrayerNameLocalizer.localizeWindowTypeWithL10n(
              l10n,
              windowType,
              jumuah: context.jumuahToday,
            )
          : missingPrayer.type.name;
      itemName = localizedPrayer;
      destination = HomeSmartActionDestination.prayer;
      recommendationType = SmartRecommendationType.missedPrayer;
      reasonCode = SmartReasonCode.incompleteToday;
      targetType = SmartItemType.prayer;
      targetId = missingPrayer.type.name;
    }

    // 2. Check for Dhikr with lowest remaining count
    if (itemName == null && context.pendingDhikrCandidates.isNotEmpty) {
      final easiestDhikr = _findEasiestDhikr(context.pendingDhikrCandidates);
      if (easiestDhikr != null) {
        itemName = DhikrL10nHelper.localizeItemTitleWithL10n(
          l10n,
          easiestDhikr.name,
        );
        destination = HomeSmartActionDestination.dhikr;
        recommendationType = SmartRecommendationType.reviewToday;
        reasonCode = SmartReasonCode.incompleteToday;
        targetType = SmartItemType.dhikr;
        targetId = easiestDhikr.name;
      }
    }

    // 3. Check for Amal
    if (itemName == null && context.pendingAmalCandidates.isNotEmpty) {
      final easiestAmal = context.pendingAmalCandidates.first;
      itemName = DailyAmalL10nHelper.localizeItemTitleWithL10n(
        l10n,
        easiestAmal.name,
      );
      destination = HomeSmartActionDestination.amal;
      recommendationType = SmartRecommendationType.reviewToday;
      reasonCode = SmartReasonCode.incompleteToday;
      targetType = SmartItemType.amal;
      targetId = easiestAmal.name;
    }

    if (itemName == null || destination == null) {
      return null;
    }

    return HomeSmartAction(
      icon: _iconForDestination(destination),
      title: l10n.homeSmartDayEndingTitle,
      subtitle: l10n.homeSmartDayEndingSubtitle(itemName),
      reason: l10n.homeSmartDayEndingReason,
      ctaLabel: l10n.homeSmartCompleteNowAction,
      destination: destination,
      recommendationType: recommendationType,
      reasonCode: reasonCode,
      targetType: targetType,
      targetId: targetId,
      targetTitleSnapshot: itemName,
    );
  }

  HomePrayerItem? _findMissingPrayer(HomeSmartContext context) {
    if (context.prayer == null) return null;
    for (final prayer in context.prayer!.prayers) {
      if (prayer.status == FardStatus.notMarked ||
          prayer.status == FardStatus.missed) {
        // Skip current active prayer window (if it's not marked, it might be handled by PrayerEndingUrgencyRule)
        if (context.currentWindowType != null) {
          final currentFard = _fardTypeFromWindowType(
            context.currentWindowType!,
          );
          if (prayer.type == currentFard) continue;
        }
        return prayer;
      }
    }
    return null;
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

  IconData _iconForDestination(HomeSmartActionDestination destination) {
    switch (destination) {
      case HomeSmartActionDestination.kaza:
      case HomeSmartActionDestination.prayer:
        return Icons.access_time_rounded;
      case HomeSmartActionDestination.amal:
        return Icons.check_box_outline_blank;
      case HomeSmartActionDestination.dhikr:
        return Icons.track_changes_outlined;
      default:
        return Icons.info_outline_rounded;
    }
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

  HomePrayerType? _fardTypeFromWindowType(PrayerWindowType type) {
    switch (type) {
      case PrayerWindowType.fajr:
        return HomePrayerType.fajr;
      case PrayerWindowType.dhuhr:
        return HomePrayerType.dhuhr;
      case PrayerWindowType.asr:
        return HomePrayerType.asr;
      case PrayerWindowType.maghrib:
        return HomePrayerType.maghrib;
      case PrayerWindowType.isha:
        return HomePrayerType.isha;
      default:
        return null;
    }
  }
}
