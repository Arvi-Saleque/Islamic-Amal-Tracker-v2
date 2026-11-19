/// Screen time (phase 4): the phone's own usage numbers, read on the phone
/// and kept there (never synced or shared). Pure rules here.
library;

/// How the user sees an app.
enum AppKind {
  work('work'),
  neutral('neutral'),
  waste('waste');

  const AppKind(this.value);

  final String value;

  static AppKind? fromValue(Object? value) {
    for (final kind in values) {
      if (kind.value == value) return kind;
    }
    return null;
  }
}

// android.content.pm.ApplicationInfo.CATEGORY_*.
const _categoryGame = 0;
const _categoryVideo = 2;
const _categorySocial = 4;
const _categoryNews = 5;
const _categoryProductivity = 7;

/// The kind an app starts with, from Android's category: games, video,
/// social and news are time-wasters, productivity is work, the rest is
/// neutral (the user can change any of them).
AppKind defaultAppKind(int category) => switch (category) {
  _categoryGame ||
  _categoryVideo ||
  _categorySocial ||
  _categoryNews => AppKind.waste,
  _categoryProductivity => AppKind.work,
  _ => AppKind.neutral,
};

/// One app's time in a day.
class AppUsage {
  const AppUsage({
    required this.packageName,
    required this.label,
    required this.category,
    required this.ms,
  });

  final String packageName;
  final String label;

  /// Android's category, -1 when unknown.
  final int category;
  final int ms;

  static AppUsage? fromJson(Object? json) {
    if (json is! Map) return null;
    final pkg = json['package'];
    if (pkg is! String || pkg.isEmpty) return null;
    final ms = json['ms'];
    return AppUsage(
      packageName: pkg,
      label: json['label'] is String ? json['label'] as String : pkg,
      category: json['category'] is int ? json['category'] as int : -1,
      ms: ms is int ? ms : (ms is num ? ms.toInt() : 0),
    );
  }
}

/// What the phone returned for a day and its windows.
class ScreenTimeRaw {
  const ScreenTimeRaw({
    required this.apps,
    required this.unlocks,
    required this.windows,
  });

  final List<AppUsage> apps;
  final int unlocks;

  /// Per window (in the order asked): package → ms.
  final List<Map<String, int>> windows;

  static ScreenTimeRaw? fromJson(Object? json) {
    if (json is! Map) return null;
    final apps = [
      for (final a in json['apps'] is List ? json['apps'] as List : const [])
        ?AppUsage.fromJson(a),
    ];
    final windows = [
      for (final w
          in json['windows'] is List ? json['windows'] as List : const [])
        if (w is Map)
          {
            for (final entry in w.entries)
              if (entry.key is String && entry.value is num)
                entry.key as String: (entry.value as num).toInt(),
          }
        else
          <String, int>{},
    ];
    return ScreenTimeRaw(
      apps: apps,
      unlocks: json['unlocks'] is int ? json['unlocks'] as int : 0,
      windows: windows,
    );
  }
}

/// A time window the phone time is measured in.
enum ScreenWindowKind { focusBlock, prayer }

class ScreenWindow {
  const ScreenWindow({
    required this.kind,
    required this.start,
    required this.end,
  });

  final ScreenWindowKind kind;
  final DateTime start;
  final DateTime end;
}

/// The day's summary.
class ScreenTimeSummary {
  const ScreenTimeSummary({
    required this.totalMs,
    required this.wasteMs,
    required this.topWaste,
    required this.topApps,
    required this.unlocks,
    required this.inFocusBlocksMs,
    required this.inPrayerMs,
    required this.hasFocusBlocks,
    required this.hasPrayerWindows,
  });

  final int totalMs;
  final int wasteMs;

  /// Time-wasting apps, most time first.
  final List<AppUsage> topWaste;

  /// Every app, most time first.
  final List<AppUsage> topApps;
  final int unlocks;

  /// Phone time (work apps left out) during study / work / skill blocks.
  final int inFocusBlocksMs;

  /// Phone time (work apps left out) from a prayer's start until it was
  /// marked (at most an hour, or the next prayer).
  final int inPrayerMs;
  final bool hasFocusBlocks;
  final bool hasPrayerWindows;
}

/// Common apps whose Android category gives a wrong first guess: browsers
/// and messengers are ordinary, mail and office apps are work. The user can
/// still change any of them.
const knownAppKinds = <String, AppKind>{
  'com.android.chrome': AppKind.neutral,
  'org.mozilla.firefox': AppKind.neutral,
  'com.brave.browser': AppKind.neutral,
  'com.microsoft.emmx': AppKind.neutral,
  'com.opera.browser': AppKind.neutral,
  'com.opera.mini.native': AppKind.neutral,
  'com.sec.android.app.sbrowser': AppKind.neutral,
  'com.whatsapp': AppKind.neutral,
  'com.whatsapp.w4b': AppKind.neutral,
  'org.telegram.messenger': AppKind.neutral,
  'com.facebook.orca': AppKind.neutral,
  'com.imo.android.imoim': AppKind.neutral,
  'com.viber.voip': AppKind.neutral,
  'com.google.android.apps.messaging': AppKind.neutral,
  'com.google.android.dialer': AppKind.neutral,
  'com.google.android.gm': AppKind.work,
  'com.microsoft.office.outlook': AppKind.work,
  'com.google.android.apps.docs': AppKind.work,
  'com.google.android.apps.docs.editors.docs': AppKind.work,
  'com.google.android.apps.docs.editors.sheets': AppKind.work,
  'com.google.android.apps.docs.editors.slides': AppKind.work,
  'com.google.android.calendar': AppKind.work,
  'com.google.android.keep': AppKind.work,
  'com.microsoft.office.officehubrow': AppKind.work,
  'com.microsoft.teams': AppKind.work,
  'us.zoom.videomeetings': AppKind.work,
  'com.google.android.apps.classroom': AppKind.work,
};

/// The user's choice, else a known app's kind, else Android's category.
AppKind kindOf(AppUsage app, Map<String, AppKind> overrides) =>
    overrides[app.packageName] ??
    knownAppKinds[app.packageName] ??
    defaultAppKind(app.category);

ScreenTimeSummary summarizeScreenTime({
  required ScreenTimeRaw raw,
  required List<ScreenWindow> windows,
  required Map<String, AppKind> overrides,
}) {
  final apps = [...raw.apps]..sort((a, b) => b.ms.compareTo(a.ms));
  final kinds = {for (final a in apps) a.packageName: kindOf(a, overrides)};
  final waste = apps
      .where((a) => kinds[a.packageName] == AppKind.waste)
      .toList();

  int notWork(Map<String, int> totals) => totals.entries
      .where(
        (e) =>
            (kinds[e.key] ?? overrides[e.key] ?? knownAppKinds[e.key]) !=
            AppKind.work,
      )
      .fold<int>(0, (sum, e) => sum + e.value);

  var inBlocks = 0, inPrayer = 0;
  for (var i = 0; i < windows.length && i < raw.windows.length; i++) {
    final ms = notWork(raw.windows[i]);
    if (windows[i].kind == ScreenWindowKind.focusBlock) {
      inBlocks += ms;
    } else {
      inPrayer += ms;
    }
  }
  return ScreenTimeSummary(
    totalMs: apps.fold<int>(0, (sum, a) => sum + a.ms),
    wasteMs: waste.fold<int>(0, (sum, a) => sum + a.ms),
    topWaste: waste,
    topApps: apps,
    unlocks: raw.unlocks,
    inFocusBlocksMs: inBlocks,
    inPrayerMs: inPrayer,
    hasFocusBlocks: windows.any((w) => w.kind == ScreenWindowKind.focusBlock),
    hasPrayerWindows: windows.any((w) => w.kind == ScreenWindowKind.prayer),
  );
}

/// The categories whose own blocks count as focus time.
const screenFocusCategories = {'study', 'work', 'skill'};

/// Longest a prayer window counts when the prayer is not marked earlier.
const screenPrayerWindowMinutes = 60;

/// A prayer's window: from its start until it was marked, at most an hour
/// and never past the next prayer. Null when it has not started by [now].
ScreenWindow? prayerScreenWindow({
  required DateTime start,
  required DateTime nextStart,
  required DateTime? markedAt,
  required DateTime now,
}) {
  if (!start.isBefore(now)) return null;
  var end = start.add(const Duration(minutes: screenPrayerWindowMinutes));
  if (nextStart.isBefore(end)) end = nextStart;
  if (markedAt != null && markedAt.isAfter(start) && markedAt.isBefore(end)) {
    end = markedAt;
  }
  if (end.isAfter(now)) end = now;
  if (!end.isAfter(start)) return null;
  return ScreenWindow(kind: ScreenWindowKind.prayer, start: start, end: end);
}
