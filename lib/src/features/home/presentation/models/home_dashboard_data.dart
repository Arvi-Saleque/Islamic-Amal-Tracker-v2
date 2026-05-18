// Data models for the Home (Today) dashboard.
// These are pure data classes — no Riverpod dependencies.

class HomeDateData {
  const HomeDateData({
    required this.gregorianFull,
    required this.bengaliFull,
    required this.hijriFull,
    required this.hijriMonthName,
    required this.isJumuah,
  });

  final String gregorianFull;
  final String bengaliFull;
  final String hijriFull;
  final String hijriMonthName;
  final bool isJumuah;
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

class HomeAmalSummary {
  const HomeAmalSummary({
    required this.completed,
    required this.total,
    required this.topItems,
  });

  final int completed;
  final int total;
  final List<HomeAmalItem> topItems;

  double get progress => total == 0 ? 0.0 : completed / total;
}

class HomeAmalItem {
  const HomeAmalItem({required this.name, required this.isDone});

  final String name;
  final bool isDone;
}

class HomeDhikrSummary {
  const HomeDhikrSummary({
    required this.completedCount,
    required this.totalCount,
    required this.completedItems,
    required this.totalItems,
  });

  final int completedCount;
  final int totalCount;
  final int completedItems;
  final int totalItems;

  double get progress =>
      totalCount == 0 ? 0.0 : (completedCount / totalCount).clamp(0.0, 1.0);
}
