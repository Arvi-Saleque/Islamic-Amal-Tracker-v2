import '../../../../core/database/database_enums.dart';
import '../../../prayer/data/prayer_time_models.dart';
import '../../../prayer/domain/prayer_window_resolver.dart';

// Data models for the Home (Today) dashboard.
// These are pure data classes — no Riverpod dependencies.

class HomeDateData {
  const HomeDateData({
    required this.gregorianFull,
    required this.gregorianShort,
    required this.bengaliFull,
    required this.bengaliBanglaFull,
    required this.hijriFull,
    required this.hijriEnglishFull,
    required this.hijriMonthName,
    required this.isJumuah,
    required this.gregorianDayName,
    required this.gregorianMonthName,
    required this.banglaWeekday,
  });

  /// Full Gregorian: "Monday, 18 May 2026"
  final String gregorianFull;

  /// Short Gregorian: "18 May 2026"
  final String gregorianShort;

  /// Gregorian months in Bangla script: "সোমবার, ১৮ মে ২০২৬"
  final String bengaliFull;

  /// Proper Bangla solar (Bangla Saal) calendar: "৪ জ্যৈষ্ঠ ১৪৩৩"
  final String bengaliBanglaFull;

  final String hijriFull;
  final String hijriEnglishFull;
  final String hijriMonthName;
  final bool isJumuah;

  /// English weekday name: "Monday"
  final String gregorianDayName;

  /// English month name: "May"
  final String gregorianMonthName;

  /// Bangla weekday name: "সোমবার"
  final String banglaWeekday;
}

class HomePrayerSummary {
  const HomePrayerSummary({
    required this.completed,
    required this.total,
    required this.prayers,
  });

  final int completed;
  final int total;
  final List<HomePrayerItem> prayers;

  double get progress => total == 0 ? 0.0 : completed / total;
}

enum HomePrayerType { fajr, dhuhr, asr, maghrib, isha, jumuah }

class HomePrayerItem {
  const HomePrayerItem({
    required this.type,
    required this.status,
    required this.isJumuah,
    this.completedAt,
  });

  final HomePrayerType type;
  final FardStatus status;
  final bool isJumuah;
  final DateTime? completedAt;
}

enum HomePrayerHeroStatus {
  notConfigured,
  loading,
  ready,
  error,
  noMoreToday,
  locationDisabled,
  permissionDenied,
  noInternet,
}

enum HomePrayerHeroError {
  locationTimeout,
  dbError,
  networkError,
  settingsChangeRequired,
  unknown,
}

class HomePrayerHeroState {
  const HomePrayerHeroState({
    required this.status,
    required this.summary,
    this.nextWindowType,
    this.nextPrayerTime,
    this.currentWindowType,
    this.currentPrayerRange,
    this.currentWindowStart,
    this.currentWindowEnd,
    this.currentWindowProgress,
    this.times,
    this.errorType,
    this.isOfflineCache = false,
  });

  final HomePrayerHeroStatus status;
  final HomePrayerSummary summary;
  final PrayerWindowType? nextWindowType;
  final DateTime? nextPrayerTime;
  final PrayerWindowType? currentWindowType;
  final String? currentPrayerRange;
  final DateTime? currentWindowStart;
  final DateTime? currentWindowEnd;
  final double? currentWindowProgress;
  final DailyPrayerTimes? times;
  final HomePrayerHeroError? errorType;
  final bool isOfflineCache;

  bool get hasNextPrayer => nextWindowType != null && nextPrayerTime != null;
}

class HomeAmalSummary {
  const HomeAmalSummary({
    required this.completed,
    required this.partial,
    required this.total,
    required this.topItems,
    required this.extraPendingCount,
  });

  final int completed;
  final int partial;
  final int total;

  /// Pending + up to 1 partial items to preview (max 3 total).
  final List<HomeAmalItem> topItems;

  /// Pending items beyond the first 3 (for the "+ N more" label).
  final int extraPendingCount;

  double get progress => total == 0 ? 0.0 : completed / total;
  int get pending => total - completed - partial;
}

class HomeAmalItem {
  const HomeAmalItem({
    required this.name,
    required this.isDone,
    this.isPartial = false,
    this.categoryName,
  });

  final String name;
  final bool isDone;
  final bool isPartial;
  final String? categoryName;
}

class HomeDhikrItem {
  const HomeDhikrItem({
    required this.name,
    required this.completedCount,
    required this.targetCount,
    required this.isCompleted,
  });

  final String name;
  final int completedCount;
  final int targetCount;
  final bool isCompleted;

  double get progress =>
      targetCount == 0 ? 0.0 : (completedCount / targetCount).clamp(0.0, 1.0);
}

class HomeDhikrSummary {
  const HomeDhikrSummary({
    required this.completedCount,
    required this.totalCount,
    required this.completedItems,
    required this.totalItems,
    required this.topActiveItems,
  });

  final int completedCount;
  final int totalCount;
  final int completedItems;
  final int totalItems;

  /// Up to 2 active (started but not finished) items, or the 2 items with the
  /// lowest completion ratio when nothing is in-progress.
  /// Empty when all items are completed or there are no items.
  final List<HomeDhikrItem> topActiveItems;

  double get progress =>
      totalCount == 0 ? 0.0 : (completedCount / totalCount).clamp(0.0, 1.0);

  bool get allItemsCompleted => totalItems > 0 && completedItems == totalItems;
}
