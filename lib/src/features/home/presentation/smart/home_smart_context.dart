
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/utils/prayer_name_localizer.dart';
import '../../../prayer/domain/prayer_window_resolver.dart';
import '../../../smart/data/smart_event_types.dart';
import '../models/home_dashboard_data.dart';
import 'home_smart_config.dart';

class HomeSmartContext {
  const HomeSmartContext({
    required this.pendingAmalCandidates,
    required this.pendingDhikrCandidates,
    required this.prayer,
    required this.prayerHero,
    required this.amal,
    required this.dhikr,
    required this.now,
    required this.l10n,
  });

  final List<HomeAmalItem> pendingAmalCandidates;
  final List<HomeDhikrItem> pendingDhikrCandidates;
  final HomePrayerSummary? prayer;
  final HomePrayerHeroState? prayerHero;
  final HomeAmalSummary? amal;
  final HomeDhikrSummary? dhikr;
  final DateTime now;
  final AppLocalizations l10n;

  DateTime get today => DateTime(now.year, now.month, now.day);

  // Prayer Info
  String? get currentPrayerName => currentWindowType != null
      ? PrayerNameLocalizer.localizeWindowTypeWithL10n(l10n, currentWindowType!)
      : null;
  String? get nextPrayerName => nextWindowType != null
      ? PrayerNameLocalizer.localizeWindowTypeWithL10n(l10n, nextWindowType!)
      : null;

  PrayerWindowType? get currentWindowType => prayerHero?.currentWindowType;
  PrayerWindowType? get nextWindowType => prayerHero?.nextWindowType;
  
  DateTime? get nextPrayerTime => prayerHero?.nextPrayerTime;
  DateTime? get currentWindowStart => prayerHero?.currentWindowStart;
  DateTime? get currentWindowEnd => prayerHero?.currentWindowEnd;

  Duration? get timeRemainingInCurrentWindow => currentWindowEnd?.difference(now);

  bool get prayerTimesAvailable => prayerHero?.status == HomePrayerHeroStatus.ready;

  // Completed logic
  bool get allCoreTasksComplete {
    final prayersDone = (prayer?.completed ?? 0) >= (prayer?.total ?? 1);
    final amalDone = (amal?.completed ?? 0) >= (amal?.total ?? 1);
    final isDhikrDone = (dhikr?.completedItems ?? 0) >= (dhikr?.totalItems ?? 1) || (dhikr?.totalItems == 0);
    return prayersDone && amalDone && isDhikrDone;
  }

  int get pendingTotalCount =>
      (amal?.pending ?? 0) + (dhikr != null ? (dhikr!.totalItems - dhikr!.completedItems) : 0);

  bool get hasManyPendingItems => pendingTotalCount > 3;

  HomePrayerItem? get recentlyCompletedPrayer {
    if (prayer == null || prayer!.prayers.isEmpty) return null;
    
    // Find the prayer completed most recently
    HomePrayerItem? mostRecent;
    for (final item in prayer!.prayers) {
      if (item.status == FardStatus.prayed || item.status == FardStatus.excused) {
        if (item.completedAt != null) {
          if (mostRecent == null || mostRecent.completedAt == null || item.completedAt!.isAfter(mostRecent.completedAt!)) {
            mostRecent = item;
          }
        }
      }
    }
    return mostRecent;
  }

  // Helpers
  bool get isPrayerWindowEndingSoon {
    final rem = timeRemainingInCurrentWindow;
    if (rem == null) return false;
    return !rem.isNegative && rem < const Duration(minutes: HomeSmartConfig.prayerEndingUrgencyMinutes);
  }

  bool get isFajrWindowActive => currentWindowType == PrayerWindowType.fajr;
  bool get isCurrentPrayerWindowActive => currentWindowType != null;

  bool get isDayEnding => currentWindowType == PrayerWindowType.isha;

  bool get hasPendingMorningRoutine => _hasPendingAmalInSlot(SmartRoutineSlot.morning);
  bool get hasPendingEveningRoutine => _hasPendingAmalInSlot(SmartRoutineSlot.afterAsr) || _hasPendingAmalInSlot(SmartRoutineSlot.afterMaghrib);
  bool get hasPendingBeforeSleepRoutine => _hasPendingAmalInSlot(SmartRoutineSlot.beforeSleep);
  bool get hasPendingAfterIshaRoutine => _hasPendingAmalInSlot(SmartRoutineSlot.afterIsha);

  bool get hasAnyPendingRoutineForCurrentSlot {
    if (currentWindowType == PrayerWindowType.fajr) {
      return _hasPendingAmalInSlot(SmartRoutineSlot.afterFajr) || hasPendingMorningRoutine;
    } else if (currentWindowType == PrayerWindowType.asr) {
      return _hasPendingAmalInSlot(SmartRoutineSlot.afterAsr) || hasPendingEveningRoutine;
    } else if (currentWindowType == PrayerWindowType.isha) {
      return _hasPendingAmalInSlot(SmartRoutineSlot.afterIsha) || hasPendingBeforeSleepRoutine;
    }
    return false;
  }


  bool _hasPendingAmalInSlot(SmartRoutineSlot slot) {
    return pendingAmalCandidates.any((item) {
      if (item.routineSlot != null) {
        if (slot == SmartRoutineSlot.morning || slot == SmartRoutineSlot.afterFajr) {
          return item.routineSlot == RoutineSlot.morning || item.routineSlot == RoutineSlot.afterFajr;
        }
        if (slot == SmartRoutineSlot.afterAsr || slot == SmartRoutineSlot.afterMaghrib) {
          return item.routineSlot == RoutineSlot.afterAsr || item.routineSlot == RoutineSlot.afterMaghrib;
        }
        if (slot == SmartRoutineSlot.afterIsha) {
          return false;
        }
        if (slot == SmartRoutineSlot.beforeSleep) {
          return item.routineSlot == RoutineSlot.beforeSleep;
        }
        if (slot == SmartRoutineSlot.friday) {
          return item.routineSlot == RoutineSlot.friday;
        }
        return false;
      }

      final cat = item.categoryName?.toLowerCase() ?? '';
      final name = item.name.toLowerCase();
      final text = '$cat $name';
      
      switch (slot) {
        case SmartRoutineSlot.morning:
        case SmartRoutineSlot.afterFajr:
          return text.contains('morning') || text.contains('fajr') || text.contains('am') || text.contains('সকাল') || text.contains('ফজর');
        case SmartRoutineSlot.afterAsr:
        case SmartRoutineSlot.afterMaghrib:
          return text.contains('evening') || text.contains('asr') || text.contains('maghrib') || text.contains('pm') || text.contains('সন্ধ্যা') || text.contains('আসর') || text.contains('মাগরিব');
        case SmartRoutineSlot.afterIsha:
          return text.contains('isha') || text.contains('এশা');
        case SmartRoutineSlot.beforeSleep:
          return text.contains('sleep') || text.contains('night') || text.contains('রাত') || text.contains('ঘুমা');
        default:
          return false;
      }
    });
  }
}
