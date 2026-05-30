import '../../../../core/database/database_enums.dart';
import '../../../prayer/domain/prayer_window_resolver.dart';
import '../models/home_dashboard_data.dart';

enum HomeSmartActionKind {
  unavailable,
  setPrayerTimes,
  activePrayer,
  missedPrayer,
  missedJumuah,
  upcomingPrayer,
  continueDhikr,
  amal,
  dhikr,
  review,
  done,
}

enum HomeSmartActionDestination { prayer, kaza, amal, dhikr, stats }

class HomeSmartActionResolution {
  const HomeSmartActionResolution({
    required this.kind,
    required this.destination,
    this.prayerItem,
    this.prayerWindowType,
    this.prayerTime,
    this.amalItem,
    this.dhikrItem,
  });

  final HomeSmartActionKind kind;
  final HomeSmartActionDestination destination;
  final HomePrayerItem? prayerItem;
  final PrayerWindowType? prayerWindowType;
  final DateTime? prayerTime;
  final HomeAmalItem? amalItem;
  final HomeDhikrItem? dhikrItem;
}

class HomeSmartActionResolver {
  const HomeSmartActionResolver._();

  static HomeSmartActionResolution resolve({
    required HomePrayerSummary? prayer,
    required HomePrayerHeroState? prayerHero,
    required HomeAmalSummary? amal,
    required HomeDhikrSummary? dhikr,
    required DateTime now,
  }) {
    if (prayerHero == null) {
      return const HomeSmartActionResolution(
        kind: HomeSmartActionKind.unavailable,
        destination: HomeSmartActionDestination.stats,
      );
    }

    if (prayerHero.status == HomePrayerHeroStatus.notConfigured) {
      return const HomeSmartActionResolution(
        kind: HomeSmartActionKind.setPrayerTimes,
        destination: HomeSmartActionDestination.prayer,
      );
    }

    if (prayer == null || amal == null || dhikr == null) {
      return const HomeSmartActionResolution(
        kind: HomeSmartActionKind.unavailable,
        destination: HomeSmartActionDestination.stats,
      );
    }

    final activePrayer = _findActivePrayer(prayer, prayerHero);
    if (activePrayer != null) {
      return HomeSmartActionResolution(
        kind: HomeSmartActionKind.activePrayer,
        destination: HomeSmartActionDestination.prayer,
        prayerItem: activePrayer,
      );
    }

    final missedPrayer = _findMissedPrayer(prayer);
    if (missedPrayer != null) {
      return HomeSmartActionResolution(
        kind: missedPrayer.isJumuah
            ? HomeSmartActionKind.missedJumuah
            : HomeSmartActionKind.missedPrayer,
        destination: missedPrayer.isJumuah
            ? HomeSmartActionDestination.prayer
            : HomeSmartActionDestination.kaza,
        prayerItem: missedPrayer,
      );
    }

    final upcomingPrayer = _findUpcomingPrayer(prayerHero, now);
    if (upcomingPrayer != null) {
      return HomeSmartActionResolution(
        kind: HomeSmartActionKind.upcomingPrayer,
        destination: HomeSmartActionDestination.prayer,
        prayerWindowType: upcomingPrayer.type,
        prayerTime: upcomingPrayer.time,
      );
    }

    final activeDhikr = _findActiveDhikr(dhikr);
    if (activeDhikr != null) {
      return HomeSmartActionResolution(
        kind: HomeSmartActionKind.continueDhikr,
        destination: HomeSmartActionDestination.dhikr,
        dhikrItem: activeDhikr,
      );
    }

    final amalItem = _findNextAmal(amal);
    if (amalItem != null) {
      return HomeSmartActionResolution(
        kind: HomeSmartActionKind.amal,
        destination: HomeSmartActionDestination.amal,
        amalItem: amalItem,
      );
    }

    final dhikrItem = _findNextDhikr(dhikr);
    if (dhikrItem != null) {
      return HomeSmartActionResolution(
        kind: HomeSmartActionKind.dhikr,
        destination: HomeSmartActionDestination.dhikr,
        dhikrItem: dhikrItem,
      );
    }

    if (!_areTrackedPrioritiesComplete(prayer, amal, dhikr)) {
      return HomeSmartActionResolution(
        kind: HomeSmartActionKind.review,
        destination: _reviewDestination(prayer, amal, dhikr),
      );
    }

    return const HomeSmartActionResolution(
      kind: HomeSmartActionKind.done,
      destination: HomeSmartActionDestination.stats,
    );
  }

  static HomePrayerItem? _findActivePrayer(
    HomePrayerSummary prayer,
    HomePrayerHeroState prayerHero,
  ) {
    final fardType = _fardTypeFromWindowType(prayerHero.currentWindowType);
    if (fardType == null) return null;

    for (final item in prayer.prayers) {
      final matchesName =
          item.type == fardType ||
          (fardType == HomePrayerType.dhuhr &&
              item.type == HomePrayerType.jumuah);
      if (matchesName && item.status == FardStatus.notMarked) return item;
    }
    return null;
  }

  static HomePrayerItem? _findMissedPrayer(HomePrayerSummary prayer) {
    for (final item in prayer.prayers) {
      if (item.status == FardStatus.missed) return item;
    }
    return null;
  }

  static ({PrayerWindowType type, DateTime time})? _findUpcomingPrayer(
    HomePrayerHeroState prayerHero,
    DateTime now,
  ) {
    final type = prayerHero.nextWindowType;
    final time = prayerHero.nextPrayerTime;
    if (type == null ||
        time == null ||
        type == prayerHero.currentWindowType ||
        _fardTypeFromWindowType(type) == null) {
      return null;
    }

    final remaining = time.difference(now);
    if (!time.isAfter(now) || remaining > const Duration(hours: 1)) {
      return null;
    }
    return (type: type, time: time);
  }

  static HomePrayerType? _fardTypeFromWindowType(PrayerWindowType? type) {
    return switch (type) {
      PrayerWindowType.fajr => HomePrayerType.fajr,
      PrayerWindowType.dhuhr => HomePrayerType.dhuhr,
      PrayerWindowType.asr => HomePrayerType.asr,
      PrayerWindowType.maghrib => HomePrayerType.maghrib,
      PrayerWindowType.isha => HomePrayerType.isha,
      _ => null,
    };
  }

  static HomeAmalItem? _findNextAmal(HomeAmalSummary amal) {
    if (amal.completed >= amal.total) return null;
    return amal.topItems.where((item) => !item.isDone).firstOrNull;
  }

  static HomeDhikrItem? _findActiveDhikr(HomeDhikrSummary dhikr) {
    return dhikr.topActiveItems
        .where((item) => !item.isCompleted && item.completedCount > 0)
        .firstOrNull;
  }

  static HomeDhikrItem? _findNextDhikr(HomeDhikrSummary dhikr) {
    if (dhikr.allItemsCompleted || dhikr.totalItems == 0) return null;
    return dhikr.topActiveItems.where((item) => !item.isCompleted).firstOrNull;
  }

  static bool _areTrackedPrioritiesComplete(
    HomePrayerSummary prayer,
    HomeAmalSummary amal,
    HomeDhikrSummary dhikr,
  ) {
    return _isPrayerSummaryComplete(prayer) &&
        amal.completed >= amal.total &&
        (dhikr.totalItems == 0 || dhikr.completedItems >= dhikr.totalItems);
  }

  static bool _isPrayerSummaryComplete(HomePrayerSummary prayer) {
    if (prayer.prayers.length < prayer.total) return false;
    return prayer.prayers.every(
      (item) => switch (item.status) {
        FardStatus.prayed || FardStatus.kaza || FardStatus.excused => true,
        FardStatus.notMarked || FardStatus.missed => false,
      },
    );
  }

  static HomeSmartActionDestination _reviewDestination(
    HomePrayerSummary prayer,
    HomeAmalSummary amal,
    HomeDhikrSummary dhikr,
  ) {
    if (!_isPrayerSummaryComplete(prayer)) {
      return HomeSmartActionDestination.prayer;
    }
    if (amal.completed < amal.total) return HomeSmartActionDestination.amal;
    if (dhikr.totalItems > 0 && dhikr.completedItems < dhikr.totalItems) {
      return HomeSmartActionDestination.dhikr;
    }
    return HomeSmartActionDestination.stats;
  }
}
