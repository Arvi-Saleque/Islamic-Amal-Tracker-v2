import 'package:flutter/material.dart';

import '../../../../../core/database/database_enums.dart';
import '../../../../prayer/domain/prayer_window_resolver.dart';
import '../../../../../core/utils/prayer_name_localizer.dart';
import '../../models/home_dashboard_data.dart';
import '../home_smart_action.dart';
import '../home_smart_context.dart';
import '../home_smart_rule.dart';
import '../../../../smart/data/smart_event_types.dart';

class PrayerEndingUrgencyRule extends HomeSmartRule {
  const PrayerEndingUrgencyRule();

  @override
  String get id => 'prayer_ending_urgency';

  @override
  int get priority => 10;

  @override
  HomeSmartAction? evaluate(HomeSmartContext context) {
    final prayerHero = context.prayerHero;
    final prayer = context.prayer;

    if (prayerHero == null || prayer == null) return null;
    if (prayerHero.status != HomePrayerHeroStatus.ready) return null;

    final currentWindow = prayerHero.currentWindowType;
    final windowEnd = prayerHero.currentWindowEnd;

    if (currentWindow == null || windowEnd == null) return null;

    // We only care if it's a Fard prayer window
    final fardType = _fardTypeFromWindowType(currentWindow);
    if (fardType == null) return null;

    if (!context.isPrayerWindowEndingSoon) {
      return null;
    }

    // Check if the prayer is not marked yet
    HomePrayerItem? activePrayerItem;
    for (final item in prayer.prayers) {
      final matchesName =
          item.type == fardType ||
          (fardType == HomePrayerType.dhuhr &&
              item.type == HomePrayerType.jumuah);
      if (matchesName && item.status == FardStatus.notMarked) {
        activePrayerItem = item;
        break;
      }
    }

    if (activePrayerItem == null) return null;

    final l10n = context.l10n;
    final prayerName = PrayerNameLocalizer.localizeWithL10n(
      l10n,
      activePrayerItem.type.name,
      jumuah: context.jumuahToday,
    );

    return HomeSmartAction(
      icon: Icons.warning_amber_rounded,
      title: l10n.homeSmartPrayerEndingTitle(prayerName),
      subtitle: l10n.homeSmartPrayerEndingSubtitle,
      reason: l10n.homeSmartPrayerEndingReason,
      ctaLabel: l10n.homeSmartOpenPrayerAction,
      destination: HomeSmartActionDestination.prayer,
      recommendationType: SmartRecommendationType.currentPrayer,
      reasonCode: SmartReasonCode.prayerEndingSoon,
      targetType: SmartItemType.prayer,
      targetId: activePrayerItem.type.name,
      targetTitleSnapshot: prayerName,
    );
  }

  HomePrayerType? _fardTypeFromWindowType(PrayerWindowType? type) {
    return switch (type) {
      PrayerWindowType.fajr => HomePrayerType.fajr,
      PrayerWindowType.dhuhr => HomePrayerType.dhuhr,
      PrayerWindowType.asr => HomePrayerType.asr,
      PrayerWindowType.maghrib => HomePrayerType.maghrib,
      PrayerWindowType.isha => HomePrayerType.isha,
      _ => null,
    };
  }
}
