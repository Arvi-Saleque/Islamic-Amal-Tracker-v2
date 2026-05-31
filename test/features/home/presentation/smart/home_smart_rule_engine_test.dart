import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/models/home_dashboard_data.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/home_smart_action.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/home_smart_context.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/smart/home_smart_rule_engine.dart';

// Mocks could go here, but testing the pure data flow with fallback
void main() {
  group('HomeSmartRuleEngine Tests', () {
    test('Returns unavailable when prayer hero is null', () {
      final engine = HomeSmartRuleEngine();
      final context = HomeSmartContext(
        pendingAmalCandidates: const [],
        pendingDhikrCandidates: const [],
        prayer: null,
        prayerHero: null,
        amal: null,
        dhikr: null,
        now: DateTime.now(),
        // Just mock some l10n logic if needed, but since it's just dart tests, 
        // we might not have a real BuildContext/AppLocalizations easily available 
        // without a widget test wrapper. We can test it with a stub or widget.
        l10n: lookupAppLocalizations(const Locale('en')),
      );

      final action = engine.resolve(context);
      expect(action.destination, HomeSmartActionDestination.stats);
      expect(action.title, 'Guidance will return shortly');
    });

    test('Returns setPrayerTimes when prayer hero is notConfigured', () {
      final engine = HomeSmartRuleEngine();
      final context = HomeSmartContext(
        pendingAmalCandidates: const [],
        pendingDhikrCandidates: const [],
        prayer: null,
        prayerHero: const HomePrayerHeroState(
          status: HomePrayerHeroStatus.notConfigured,
          summary: HomePrayerSummary(completed: 0, total: 0, prayers: []),
        ),
        amal: null,
        dhikr: null,
        now: DateTime.now(),
        l10n: lookupAppLocalizations(const Locale('en')),
      );

      final action = engine.resolve(context);
      expect(action.destination, HomeSmartActionDestination.prayer);
      expect(action.title, 'Set up your local prayer times');
    });
  });
}
