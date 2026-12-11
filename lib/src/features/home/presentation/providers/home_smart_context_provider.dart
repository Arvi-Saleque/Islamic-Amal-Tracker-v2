import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations_provider.dart';
import '../../../../shared/providers/minute_ticker_provider.dart';
import '../../../prayer/data/prayer_settings_repository.dart';
import 'home_dashboard_provider.dart';
import '../smart/home_smart_context.dart';

final homeSmartContextProvider = Provider<AsyncValue<HomeSmartContext>>((ref) {
  final prayerAsync = ref.watch(homePrayerSummaryProvider);
  final amalAsync = ref.watch(homeAmalSummaryProvider);
  final dhikrAsync = ref.watch(homeDhikrSummaryProvider);
  final prayerHero = ref.watch(homePrayerHeroProvider);
  final now = ref.watch(minuteTickerProvider);
  final l10n = ref.watch(appLocalizationsProvider);
  final jumuahToday = ref.watch(
    jumuahOnDateProvider(DateTime(now.year, now.month, now.day)),
  );

  if (prayerAsync.isLoading || amalAsync.isLoading || dhikrAsync.isLoading) {
    return const AsyncValue.loading();
  }

  if (prayerAsync.hasError) {
    return AsyncValue.error(prayerAsync.error!, prayerAsync.stackTrace!);
  }
  if (amalAsync.hasError) {
    return AsyncValue.error(amalAsync.error!, amalAsync.stackTrace!);
  }
  if (dhikrAsync.hasError) {
    return AsyncValue.error(dhikrAsync.error!, dhikrAsync.stackTrace!);
  }

  final prayer = prayerAsync.requireValue;
  final amal = amalAsync.requireValue;
  final dhikr = dhikrAsync.requireValue;

  return AsyncValue.data(
    HomeSmartContext(
      pendingAmalCandidates: amal.allPendingItems,
      pendingDhikrCandidates: dhikr.allPendingItems,
      prayer: prayer,
      prayerHero: prayerHero,
      amal: amal,
      dhikr: dhikr,
      now: now,
      l10n: l10n,
      jumuahToday: jumuahToday,
    ),
  );
});
