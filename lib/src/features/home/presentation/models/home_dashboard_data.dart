import '../../../prayer/data/prayer_time_models.dart';

// Data models for the Home (Today) dashboard.
// These are pure data classes — no Riverpod dependencies.

class HomeDateData {
  const HomeDateData({
    required this.gregorianFull,
    required this.gregorianShort,
    required this.bengaliFull,
    required this.bengaliBanglaFull,
    required this.hijriFull,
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

class HomePrayerItem {
  const HomePrayerItem({
    required this.name,
    required this.status,
    required this.isJumuah,
  });

  /// status: 'prayed' | 'missed' | 'pending' | 'kaza' | 'excused'
  final String name;
  final String status;
  final bool isJumuah;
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

class HomePrayerHeroState {
  const HomePrayerHeroState({
    required this.status,
    required this.summary,
    this.nextPrayerName,
    this.nextPrayerTime,
    this.currentPrayerName,
    this.currentPrayerRange,
    this.times,
    this.locationError,
  });

  final HomePrayerHeroStatus status;
  final HomePrayerSummary summary;
  final String? nextPrayerName;
  final DateTime? nextPrayerTime;
  final String? currentPrayerName;
  final String? currentPrayerRange;
  final DailyPrayerTimes? times;
  final String? locationError;

  bool get hasNextPrayer => nextPrayerName != null && nextPrayerTime != null;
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

// ─── Aggregated Home view model ───────────────────────────────────────────────

/// Combines all home dashboard data into a single, typed object so that
/// widgets and the hero card can watch one provider instead of five.
class HomeViewModel {
  const HomeViewModel({
    required this.dateData,
    required this.insightText,
    required this.currentStreak,
    required this.overallProgress,
    required this.completedTargets,
    required this.totalTargets,
    required this.prayerSummary,
    required this.amalSummary,
    required this.dhikrSummary,
    required this.readingCount,
    required this.reflectionCount,
  });

  final HomeDateData dateData;
  final String insightText;
  final int currentStreak;

  /// 0.0–1.0, averaged across Prayer / Amal / Dhikr that have targets.
  final double overallProgress;

  /// Sum of completed prayers + amal items (used for the hero card label).
  final int completedTargets;

  /// Sum of total prayers + amal items.
  final int totalTargets;

  final HomePrayerSummary prayerSummary;
  final HomeAmalSummary amalSummary;
  final HomeDhikrSummary dhikrSummary;

  final int readingCount;
  final int reflectionCount;
}
