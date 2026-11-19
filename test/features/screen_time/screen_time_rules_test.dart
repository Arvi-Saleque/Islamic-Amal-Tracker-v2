import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/screen_time/domain/screen_time_rules.dart';

const _min = 60000;

void main() {
  test('Android categories give the starting kind', () {
    expect(defaultAppKind(0), AppKind.waste); // game
    expect(defaultAppKind(2), AppKind.waste); // video
    expect(defaultAppKind(4), AppKind.waste); // social
    expect(defaultAppKind(5), AppKind.waste); // news
    expect(defaultAppKind(7), AppKind.work); // productivity
    expect(defaultAppKind(1), AppKind.neutral); // audio
    expect(defaultAppKind(-1), AppKind.neutral); // unknown
  });

  test('known apps: browsers and messengers ordinary, mail is work', () {
    AppUsage app(String pkg, int category) =>
        AppUsage(packageName: pkg, label: pkg, category: category, ms: 1);
    expect(kindOf(app('com.android.chrome', 5), const {}), AppKind.neutral);
    expect(kindOf(app('com.whatsapp', 4), const {}), AppKind.neutral);
    expect(kindOf(app('com.google.android.gm', 4), const {}), AppKind.work);
    expect(
      kindOf(app('com.google.android.youtube', 2), const {}),
      AppKind.waste,
    );
    expect(
      kindOf(app('com.whatsapp', 4), const {'com.whatsapp': AppKind.waste}),
      AppKind.waste,
      reason: "the user's choice wins",
    );
  });

  test('the phone answer is read safely', () {
    final raw = ScreenTimeRaw.fromJson({
      'apps': [
        {'package': 'yt', 'label': 'YouTube', 'category': 2, 'ms': 50 * _min},
        {'package': '', 'ms': 1},
        'junk',
      ],
      'unlocks': 12,
      'windows': [
        {'yt': 10 * _min},
        'junk',
      ],
    })!;
    expect(raw.apps.single.label, 'YouTube');
    expect(raw.unlocks, 12);
    expect(raw.windows, [
      {'yt': 10 * _min},
      <String, int>{},
    ]);
    expect(ScreenTimeRaw.fromJson(null), isNull);
  });

  test('summary: waste, overrides, blocks and prayer windows', () {
    final now = DateTime(2026, 11, 2, 22);
    final raw = const ScreenTimeRaw(
      apps: [
        AppUsage(
          packageName: 'yt',
          label: 'YouTube',
          category: 2,
          ms: 60 * _min,
        ),
        AppUsage(
          packageName: 'fb',
          label: 'Facebook',
          category: 4,
          ms: 30 * _min,
        ),
        AppUsage(
          packageName: 'docs',
          label: 'Docs',
          category: 7,
          ms: 40 * _min,
        ),
        AppUsage(
          packageName: 'quran',
          label: 'Quran',
          category: 2,
          ms: 20 * _min,
        ),
      ],
      unlocks: 30,
      windows: [
        {'yt': 15 * _min, 'docs': 30 * _min},
        {'fb': 5 * _min},
      ],
    );
    final summary = summarizeScreenTime(
      raw: raw,
      windows: [
        ScreenWindow(kind: ScreenWindowKind.focusBlock, start: now, end: now),
        ScreenWindow(kind: ScreenWindowKind.prayer, start: now, end: now),
      ],
      overrides: const {'quran': AppKind.work},
    );
    expect(summary.totalMs, 150 * _min);
    expect(summary.wasteMs, 90 * _min);
    expect(summary.topWaste.map((a) => a.packageName), ['yt', 'fb']);
    expect(summary.topApps.first.packageName, 'yt');
    expect(summary.inFocusBlocksMs, 15 * _min, reason: 'work apps left out');
    expect(summary.inPrayerMs, 5 * _min);
    expect(summary.unlocks, 30);
    expect(summary.hasFocusBlocks, isTrue);
  });

  test('a prayer window: until marked, an hour at most, never past now', () {
    final start = DateTime(2026, 11, 2, 12, 0);
    final next = DateTime(2026, 11, 2, 15, 30);
    var w = prayerScreenWindow(
      start: start,
      nextStart: next,
      markedAt: DateTime(2026, 11, 2, 12, 20),
      now: DateTime(2026, 11, 2, 18),
    )!;
    expect(w.end, DateTime(2026, 11, 2, 12, 20));
    w = prayerScreenWindow(
      start: start,
      nextStart: next,
      markedAt: null,
      now: DateTime(2026, 11, 2, 18),
    )!;
    expect(w.end, DateTime(2026, 11, 2, 13, 0));
    w = prayerScreenWindow(
      start: start,
      nextStart: DateTime(2026, 11, 2, 12, 30),
      markedAt: null,
      now: DateTime(2026, 11, 2, 18),
    )!;
    expect(w.end, DateTime(2026, 11, 2, 12, 30));
    w = prayerScreenWindow(
      start: start,
      nextStart: next,
      markedAt: null,
      now: DateTime(2026, 11, 2, 12, 10),
    )!;
    expect(w.end, DateTime(2026, 11, 2, 12, 10));
    expect(
      prayerScreenWindow(
        start: start,
        nextStart: next,
        markedAt: null,
        now: DateTime(2026, 11, 2, 11),
      ),
      isNull,
    );
  });
}
