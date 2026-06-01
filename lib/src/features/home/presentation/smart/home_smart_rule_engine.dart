import 'package:flutter/material.dart';

import '../../../../core/database/database_enums.dart';
import '../models/home_dashboard_data.dart';
import 'home_smart_action.dart';
import 'home_smart_context.dart';
import 'home_smart_rule.dart';
import 'rules/adaptive_priority_rule.dart';
import 'rules/day_ending_completion_rule.dart';
import 'rules/low_effort_action_rule.dart';
import 'rules/post_prayer_follow_up_rule.dart';
import 'rules/prayer_ending_urgency_rule.dart';
import 'rules/prayer_window_routine_rule.dart';
import 'rules/routine_slot_intelligence_rule.dart';
import 'rules/silent_success_rule.dart';

class HomeSmartRuleEngine {
  HomeSmartRuleEngine({List<HomeSmartRule>? rules})
    : rules = List.of(rules ?? _defaultRules)
        ..sort((a, b) => a.priority.compareTo(b.priority));

  final List<HomeSmartRule> rules;

  static const List<HomeSmartRule> _defaultRules = [
    PrayerEndingUrgencyRule(),
    DayEndingCompletionRule(),
    PostPrayerFollowUpRule(),
    PrayerWindowRoutineRule(),
    RoutineSlotIntelligenceRule(),
    LowEffortActionRule(),
    AdaptivePriorityRule(),
    SilentSuccessRule(),
  ];

  HomeSmartAction resolve(HomeSmartContext context) {
    if (context.prayerHero == null) {
      return _unavailableAction(context);
    }

    if (context.prayerHero!.status == HomePrayerHeroStatus.notConfigured) {
      return _setPrayerTimesAction(context);
    }

    if (context.prayer == null ||
        context.amal == null ||
        context.dhikr == null) {
      return _unavailableAction(context);
    }

    for (final rule in rules) {
      final action = rule.evaluate(context);
      if (action != null) return action;
    }

    return _fallbackAction(context);
  }

  HomeSmartAction _unavailableAction(HomeSmartContext context) {
    final l10n = context.l10n;
    return HomeSmartAction(
      icon: Icons.sync_problem_outlined,
      title: l10n.homeSmartUnavailableTitle,
      subtitle: l10n.homeSmartUnavailableSubtitle,
      reason: l10n.homeSmartUnavailableReason,
      ctaLabel: l10n.homeSmartUnavailableAction,
      destination: HomeSmartActionDestination.stats,
    );
  }

  HomeSmartAction _setPrayerTimesAction(HomeSmartContext context) {
    final l10n = context.l10n;
    return HomeSmartAction(
      icon: Icons.location_on_outlined,
      title: l10n.homeSmartSetPrayerTimesTitle,
      subtitle: l10n.homeSmartSetPrayerTimesSubtitle,
      reason: l10n.homeSmartSetPrayerTimesReason,
      ctaLabel: l10n.homeSmartSetPrayerTimesAction,
      destination: HomeSmartActionDestination.prayer,
    );
  }

  HomeSmartAction _fallbackAction(HomeSmartContext context) {
    final l10n = context.l10n;
    final prayer = context.prayer!;
    final amal = context.amal!;
    final dhikr = context.dhikr!;

    HomeSmartActionDestination destination = HomeSmartActionDestination.stats;

    if (!_isPrayerSummaryComplete(prayer)) {
      destination = HomeSmartActionDestination.prayer;
    } else if (amal.completed < amal.total) {
      destination = HomeSmartActionDestination.amal;
    } else if (dhikr.totalItems > 0 &&
        dhikr.completedItems < dhikr.totalItems) {
      destination = HomeSmartActionDestination.dhikr;
    }

    return HomeSmartAction(
      icon: Icons.fact_check_outlined,
      title: l10n.homeSmartReviewTodayTitle,
      subtitle: l10n.homeSmartReviewTodaySubtitle,
      reason: l10n.homeSmartReviewTodayReason,
      ctaLabel: l10n.homeSmartReviewAction,
      destination: destination,
    );
  }

  bool _isPrayerSummaryComplete(HomePrayerSummary prayer) {
    if (prayer.prayers.length < prayer.total) return false;
    for (final item in prayer.prayers) {
      if (item.status == FardStatus.notMarked ||
          item.status == FardStatus.missed) {
        return false;
      }
    }
    return true;
  }
}
