import 'package:islamic_amal_tracker_v2/src/features/screen_time/domain/screen_time_rules.dart';
import 'package:islamic_amal_tracker_v2/src/features/strict/domain/salah_lock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final day = DateTime(2026, 11, 2);
  final next = DateTime(2026, 11, 3);
  DateTime at(DateTime d, int h, int m) =>
      DateTime(d.year, d.month, d.day, h, m);

  Map<String, DateTime> startsOf(DateTime d) => {
    'fajr': at(d, 4, 50),
    'dhuhr': at(d, 11, 45),
    'asr': at(d, 15, 30),
    'maghrib': at(d, 17, 15),
    'isha': at(d, 18, 30),
  };

  final starts = {day: startsOf(day), next: startsOf(next)};

  group('settings', () {
    test('missing or broken setting is off with the default rule', () {
      for (final raw in [null, '', 'not json', '[]']) {
        final s = SalahLockSettings.decode(raw);
        expect(s.on, isFalse);
        expect(s.ruleOf('fajr'), const SalahLockRule());
      }
    });

    test('round trip, values are clamped', () {
      final s = const SalahLockSettings(on: true).withRule(
        'dhuhr',
        const SalahLockRule(
          anchor: SalahLockAnchor.jamaah,
          startOffset: -10,
          length: 20,
        ),
      );
      final back = SalahLockSettings.decode(s.encode());
      expect(back.on, isTrue);
      expect(back.ruleOf('dhuhr').anchor, SalahLockAnchor.jamaah);
      expect(back.ruleOf('dhuhr').startOffset, -10);
      expect(back.ruleOf('dhuhr').length, 20);
      expect(back.ruleOf('asr'), const SalahLockRule());

      final wild = SalahLockSettings.decode(
        '{"on":true,"rules":{"asr":{"on":false,"startOffset":-500,"length":999}}}',
      );
      expect(wild.ruleOf('asr').on, isFalse);
      expect(wild.ruleOf('asr').startOffset, -60);
      expect(wild.ruleOf('asr').length, 180);
    });
  });

  group('windows', () {
    test('off gives nothing', () {
      expect(
        salahLockWindows(
          settings: const SalahLockSettings(),
          days: [day],
          starts: starts,
          jamaah: const {},
          marked: const {},
          now: at(day, 0, 0),
        ),
        isEmpty,
      );
    });

    test('from the start: start + offset for the length, sorted', () {
      final windows = salahLockWindows(
        settings: const SalahLockSettings(on: true),
        days: [day, next],
        starts: starts,
        jamaah: const {},
        marked: const {},
        now: at(day, 0, 0),
      );
      expect(windows, hasLength(10));
      final fajr = windows.first;
      expect(fajr.id, 'fajr@2026-11-02');
      expect(fajr.start, at(day, 5, 0));
      expect(fajr.end, at(day, 5, 30));
      expect(windows.last.id, 'isha@2026-11-03');
      expect(fajr.toJson()['startMs'], at(day, 5, 0).millisecondsSinceEpoch);
    });

    test('jamaat anchor, before the jamaat, falls back to the start', () {
      final settings = const SalahLockSettings(on: true)
          .withRule(
            'dhuhr',
            const SalahLockRule(
              anchor: SalahLockAnchor.jamaah,
              startOffset: -10,
              length: 30,
            ),
          )
          .withRule('asr', const SalahLockRule(anchor: SalahLockAnchor.jamaah));
      final windows = salahLockWindows(
        settings: settings,
        days: [day],
        starts: starts,
        jamaah: {
          day: {'dhuhr': at(day, 13, 15)},
        },
        marked: const {},
        now: at(day, 0, 0),
      );
      final byPrayer = {for (final w in windows) w.prayer: w};
      expect(byPrayer['dhuhr']!.start, at(day, 13, 5));
      expect(byPrayer['dhuhr']!.end, at(day, 13, 35));
      // No jamaat for Asr: measured from the start.
      expect(byPrayer['asr']!.start, at(day, 15, 40));
    });

    test(
      'a prayer turned off, a marked prayer and ended windows are left out',
      () {
        final settings = const SalahLockSettings(
          on: true,
        ).withRule('maghrib', const SalahLockRule(on: false));
        final windows = salahLockWindows(
          settings: settings,
          days: [day],
          starts: starts,
          jamaah: const {},
          marked: {'2026-11-02|asr'},
          now: at(day, 12, 15),
        );
        // Fajr ended, Dhuhr (11:55-12:25) still runs, Asr marked, Maghrib off.
        expect(windows.map((w) => w.prayer), ['dhuhr', 'isha']);
      },
    );
  });

  test('blocked apps: time-wasting kinds plus added minus removed', () {
    // Android categories: video 2, social 4, maps 6, game 0.
    const yt = AppUsage(
      packageName: 'com.example.video',
      label: 'Video',
      category: 2,
      ms: 0,
    );
    const fb = AppUsage(
      packageName: 'com.example.social',
      label: 'Social',
      category: 4,
      ms: 0,
    );
    const maps = AppUsage(
      packageName: 'com.example.maps',
      label: 'Maps',
      category: 6,
      ms: 0,
    );
    const game = AppUsage(
      packageName: 'com.example.game',
      label: 'Game',
      category: 0,
      ms: 0,
    );
    final apps = [yt, fb, maps, game];
    final base = salahLockBlocked(
      apps: apps,
      kinds: const {},
      added: const {},
      removed: const {},
    );
    expect(
      base,
      containsAll([yt.packageName, fb.packageName, game.packageName]),
    );
    expect(base, isNot(contains(maps.packageName)));

    final changed = salahLockBlocked(
      apps: apps,
      kinds: {game.packageName: AppKind.work},
      added: {maps.packageName},
      removed: {fb.packageName},
    );
    expect(changed, {yt.packageName, maps.packageName});
  });
}
