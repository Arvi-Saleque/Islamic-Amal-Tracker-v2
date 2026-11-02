import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/strict/domain/focus_lock.dart';
import 'package:islamic_amal_tracker_v2/src/features/strict/domain/salah_lock.dart';
import 'package:islamic_amal_tracker_v2/src/features/strict/domain/sleep_lock.dart';

void main() {
  final nov2 = DateTime(2026, 11, 2);
  final nov3 = DateTime(2026, 11, 3);
  final nov4 = DateTime(2026, 11, 4);
  final fajr = {
    nov2: DateTime(2026, 11, 2, 4, 50),
    nov3: DateTime(2026, 11, 3, 4, 51),
    nov4: DateTime(2026, 11, 4, 4, 52),
  };

  FocusLockWindow window(SleepLockSettings s, DateTime night) =>
      sleepLockWindowOf(settings: s, night: night, fajr: fajr, title: 'Sleep')!;

  group('settings', () {
    test('defaults: off, 23:00 until Fajr, medium, DND', () {
      for (final raw in [null, '', 'x', '[]']) {
        final s = SleepLockSettings.decode(raw);
        expect(s.on, isFalse);
        expect(s.start, 23 * 60);
        expect(s.endAtFajr, isTrue);
        expect(s.difficulty, StrictDifficulty.medium);
        expect(s.dnd, isTrue);
      }
    });

    test('round trip; a wrong minute falls back', () {
      const s = SleepLockSettings(
        on: true,
        start: 22 * 60 + 30,
        endAtFajr: false,
        end: 5 * 60,
        difficulty: StrictDifficulty.soft,
        dnd: false,
      );
      final back = SleepLockSettings.decode(s.encode());
      expect(back.encode(), s.encode());
      expect(SleepLockSettings.decode('{"start":5000}').start, 23 * 60);
    });

    test('older salah and focus settings get DND on', () {
      expect(SalahLockSettings.decode('{"on":true}').dnd, isTrue);
      expect(SalahLockSettings.decode('{"on":true,"dnd":false}').dnd, isFalse);
      expect(FocusLockSettings.decode('{"on":true}').dnd, isTrue);
      expect(
        const FocusLockSettings().copyWith(dnd: false).encode(),
        contains('"dnd":false'),
      );
    });
  });

  group('windows', () {
    test('23:00 until the next Fajr', () {
      final w = window(const SleepLockSettings(on: true), nov2);
      expect(w.start, DateTime(2026, 11, 2, 23));
      expect(w.end, DateTime(2026, 11, 3, 4, 51));
      expect(w.id, 'sleep@2026-11-02');
    });

    test('a start after midnight belongs to the night before', () {
      final w = window(const SleepLockSettings(on: true, start: 30), nov2);
      expect(w.start, DateTime(2026, 11, 3, 0, 30));
      expect(w.end, DateTime(2026, 11, 3, 4, 51));
    });

    test('a set morning end; no Fajr known uses the set end', () {
      final fixed = window(
        const SleepLockSettings(on: true, endAtFajr: false, end: 6 * 60),
        nov2,
      );
      expect(fixed.end, DateTime(2026, 11, 3, 6));
      final noFajr = sleepLockWindowOf(
        settings: const SleepLockSettings(on: true, end: 6 * 60),
        night: DateTime(2026, 11, 10),
        fajr: fajr,
        title: '',
      )!;
      expect(noFajr.end, DateTime(2026, 11, 11, 6));
    });

    test('last night still running is kept, earlier ones are not', () {
      final windows = sleepLockWindows(
        settings: const SleepLockSettings(on: true),
        nights: [DateTime(2026, 11, 1), nov2, nov3],
        fajr: fajr,
        now: DateTime(2026, 11, 3, 2),
        title: 'Sleep',
      );
      expect(windows.map((w) => w.id), [
        'sleep@2026-11-02',
        'sleep@2026-11-03',
      ]);
      expect(
        sleepLockWindows(
          settings: const SleepLockSettings(),
          nights: [nov2],
          fajr: fajr,
          now: nov2,
          title: '',
        ),
        isEmpty,
      );
    });
  });
}
