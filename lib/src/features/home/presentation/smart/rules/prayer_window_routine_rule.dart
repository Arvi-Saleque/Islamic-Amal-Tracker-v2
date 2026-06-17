import 'package:flutter/material.dart';

import '../../../../tracker/presentation/daily_amal/utils/daily_amal_l10n_helper.dart';
import '../../../../tracker/presentation/dhikr/utils/dhikr_l10n_helper.dart';
import '../../../../prayer/domain/prayer_window_resolver.dart';
import '../../../../smart/data/smart_event_types.dart';
import '../../models/home_dashboard_data.dart';
import '../home_smart_action.dart';
import '../home_smart_context.dart';
import '../home_smart_rule.dart';
import '../smart_routine_slot_matcher.dart';

class PrayerWindowRoutineRule extends HomeSmartRule {
  const PrayerWindowRoutineRule();

  @override
  String get id => 'prayer_window_routine';

  @override
  int get priority => 20;

  @override
  HomeSmartAction? evaluate(HomeSmartContext context) {
    if (!context.prayerTimesAvailable || !context.isCurrentPrayerWindowActive) {
      return null;
    }

    // Do not suggest if current prayer itself needs urgent action.
    // The engine handles this because PrayerEndingUrgencyRule has priority 10.

    final currentWindow = context.currentWindowType!;

    HomeAmalItem? selectedAmal;
    HomeDhikrItem? selectedDhikr;
    String? routineSlotLabel;

    final l10n = context.l10n;

    if (context.currentWindowType == PrayerWindowType.fajr ||
        context.currentWindowType == PrayerWindowType.ishraq) {
      selectedAmal = _findMatchingAmal(
        context.pendingAmalCandidates,
        SmartRoutineSlot.afterFajr,
      );
      selectedDhikr = _findMatchingDhikr(
        context.pendingDhikrCandidates,
        SmartRoutineSlot.afterFajr,
      );
      if (selectedAmal != null || selectedDhikr != null) {
        routineSlotLabel = SmartRoutineSlotMatcher.getRoutineSlotLabel(
          l10n,
          SmartRoutineSlot.afterFajr,
        );
      }
    } else if (context.currentWindowType == PrayerWindowType.asr ||
        context.currentWindowType == PrayerWindowType.maghrib) {
      final asrAmal = _findMatchingAmal(
        context.pendingAmalCandidates,
        SmartRoutineSlot.afterAsr,
      );
      final asrDhikr = _findMatchingDhikr(
        context.pendingDhikrCandidates,
        SmartRoutineSlot.afterAsr,
      );

      final maghribAmal = _findMatchingAmal(
        context.pendingAmalCandidates,
        SmartRoutineSlot.afterMaghrib,
      );
      final maghribDhikr = _findMatchingDhikr(
        context.pendingDhikrCandidates,
        SmartRoutineSlot.afterMaghrib,
      );

      if (asrAmal != null || asrDhikr != null) {
        selectedAmal = asrAmal;
        selectedDhikr = asrDhikr;
        routineSlotLabel = SmartRoutineSlotMatcher.getRoutineSlotLabel(
          l10n,
          SmartRoutineSlot.afterAsr,
        );
      } else if (maghribAmal != null || maghribDhikr != null) {
        selectedAmal = maghribAmal;
        selectedDhikr = maghribDhikr;
        routineSlotLabel = SmartRoutineSlotMatcher.getRoutineSlotLabel(
          l10n,
          SmartRoutineSlot.afterMaghrib,
        );
      }
    } else if (context.currentWindowType == PrayerWindowType.isha) {
      // First check for after-isha specific items
      final ishaAmal = _findMatchingAmal(
        context.pendingAmalCandidates,
        SmartRoutineSlot.afterIsha,
      );
      final ishaDhikr = _findMatchingDhikr(
        context.pendingDhikrCandidates,
        SmartRoutineSlot.afterIsha,
      );

      final sleepAmal = _findMatchingAmal(
        context.pendingAmalCandidates,
        SmartRoutineSlot.beforeSleep,
      );
      final sleepDhikr = _findMatchingDhikr(
        context.pendingDhikrCandidates,
        SmartRoutineSlot.beforeSleep,
      );

      if (ishaAmal != null || ishaDhikr != null) {
        selectedAmal = ishaAmal;
        selectedDhikr = ishaDhikr;
        routineSlotLabel = SmartRoutineSlotMatcher.getRoutineSlotLabel(
          l10n,
          SmartRoutineSlot.afterIsha,
        );
      } else if (sleepAmal != null || sleepDhikr != null) {
        selectedAmal = sleepAmal;
        selectedDhikr = sleepDhikr;
        routineSlotLabel = SmartRoutineSlotMatcher.getRoutineSlotLabel(
          l10n,
          SmartRoutineSlot.beforeSleep,
        );
      }
    }

    if (selectedAmal == null && selectedDhikr == null) return null;
    if (routineSlotLabel == null) return null;

    final isAmal = selectedAmal != null;
    final itemName = isAmal
        ? DailyAmalL10nHelper.localizeItemTitleWithL10n(l10n, selectedAmal.name)
        : DhikrL10nHelper.localizeItemTitleWithL10n(l10n, selectedDhikr!.name);
    final isStarted = isAmal
        ? selectedAmal.isPartial
        : selectedDhikr!.completedCount > 0;

    return HomeSmartAction(
      icon: isAmal
          ? Icons.check_box_outline_blank
          : Icons.track_changes_outlined,
      title: l10n.homeSmartPrayerWindowRoutineTitle(routineSlotLabel),
      subtitle: l10n.homeSmartPrayerWindowRoutineSubtitle(itemName),
      reason: l10n.homeSmar9yMnTm4NSzvG9rrwjM2ec8xZgh1cafXH8,
      ctaLabel: isStarted
          ? l10n.homeSmartContinueAction
          : l10n.homeSmartStartAction,
      destination: isAmal
          ? HomeSmartActionDestination.amal
          : HomeSmartActionDestination.dhikr,
      recommendationType: isAmal
          ? SmartRecommendationType.genericAmal
          : SmartRecommendationType.genericDhikr,
      reasonCode:
          currentWindow == PrayerWindowType.fajr ||
              currentWindow == PrayerWindowType.ishraq
          ? SmartReasonCode.afterFajrHabit
          : currentWindow == PrayerWindowType.isha
          ? SmartReasonCode.beforeSleepWindow
          : SmartReasonCode.eveningWindow,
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
}
