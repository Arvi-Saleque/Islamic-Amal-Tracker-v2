import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/focus/domain/focus_timer.dart';
import 'package:islamic_amal_tracker_v2/src/features/strict/domain/focus_lock.dart';
import 'package:islamic_amal_tracker_v2/src/features/strict/domain/salah_lock.dart';

void main() {
  final now = DateTime(2026, 11, 2, 10);
  int ms(DateTime at) => at.millisecondsSinceEpoch;

  FocusTimerState timer(
    FocusMode mode, {
    required List<(int, int?)> segments,
    int? planned,
    DateTime? stoppedAt,
  }) => FocusTimerState(
    id: 's1',
    mode: mode,
    link: const FocusLink(label: 'Math'),
    segments: segments,
    plannedMinutes: planned,
    stoppedAt: stoppedAt,
  );

  group('settings', () {
    test('missing or broken setting is off, timer on, medium', () {
      for (final raw in [null, '', 'oops', '[]']) {
        final s = FocusLockSettings.decode(raw);
        expect(s.on, isFalse);
        expect(s.timer, isTrue);
        expect(s.times, isEmpty);
        expect(s.difficulty, StrictDifficulty.medium);
      }
    });

    test('round trip and time toggles', () {
      final s = const FocusLockSettings(on: true, timer: false)
          .withTime('after_fajr', true)
          .withTime('time:abc', true)
          .withTime('after_fajr', false)
          .copyWith(difficulty: StrictDifficulty.soft);
      final back = FocusLockSettings.decode(s.encode());
      expect(back.on, isTrue);
      expect(back.timer, isFalse);
      expect(back.times, {'time:abc'});
      expect(back.difficulty, StrictDifficulty.soft);
    });

    test('unlock rules of each difficulty', () {
      final soft = StrictUnlockRule.of(StrictDifficulty.soft);
      final medium = StrictUnlockRule.of(StrictDifficulty.medium);
      expect(soft.needsSentence, isFalse);
      expect((soft.waitSeconds, soft.unlockMinutes), (10, 5));
      expect(medium.needsSentence, isTrue);
      expect(
        (medium.waitSeconds, medium.unlockMinutes, medium.maxPerDay),
        (30, 10, 3),
      );
    });
  });

  group('timer windows', () {
    test('countdown: from now for the time left', () {
      final started = now.subtract(const Duration(minutes: 10));
      final windows = focusTimerWindows(
        timer(
          FocusMode.countdown,
          segments: [(ms(started), null)],
          planned: 25,
        ),
        now: now,
        title: 'Math',
      );
      expect(windows, hasLength(1));
      expect(windows.first.start, now);
      expect(windows.first.end, now.add(const Duration(minutes: 15)));
      expect(windows.first.source, 'timer:s1');
      expect(windows.first.toJson()['title'], 'Math');
    });

    test('pomodoro: only the work rounds ahead', () {
      // 25 work / 5 break, 4 rounds; 30 min in = start of round 2.
      final started = now.subtract(const Duration(minutes: 30));
      final windows = focusTimerWindows(
        timer(FocusMode.pomodoro, segments: [(ms(started), null)]),
        now: now,
        title: 'Math',
      );
      expect(windows, hasLength(3));
      expect(windows[0].start, now);
      expect(windows[0].end, now.add(const Duration(minutes: 25)));
      expect(windows[1].start, now.add(const Duration(minutes: 30)));
      expect(windows.map((w) => w.id).toSet(), hasLength(3));
    });

    test('pomodoro on a break: the next round starts later', () {
      final started = now.subtract(const Duration(minutes: 27));
      final windows = focusTimerWindows(
        timer(FocusMode.pomodoro, segments: [(ms(started), null)]),
        now: now,
        title: 'Math',
      );
      expect(windows.first.start, now.add(const Duration(minutes: 3)));
    });

    test('stopwatch locks for a few hours, paused or stopped not at all', () {
      final started = now.subtract(const Duration(minutes: 5));
      final running = focusTimerWindows(
        timer(FocusMode.stopwatch, segments: [(ms(started), null)]),
        now: now,
        title: 'Math',
      );
      expect(
        running.single.end,
        now.add(const Duration(hours: focusLockStopwatchHours)),
      );
      expect(
        focusTimerWindows(
          timer(FocusMode.stopwatch, segments: [(ms(started), ms(now))]),
          now: now,
          title: 'Math',
        ),
        isEmpty,
      );
      expect(
        focusTimerWindows(
          timer(
            FocusMode.stopwatch,
            segments: [(ms(started), null)],
            stoppedAt: now,
          ),
          now: now,
          title: 'Math',
        ),
        isEmpty,
      );
      expect(focusTimerWindows(null, now: now, title: ''), isEmpty);
    });
  });

  test('routine time windows: picked ones that are not over', () {
    final day = DateTime(2026, 11, 2);
    FocusLockTimeSpan span(String key, int fromH, int toH) => FocusLockTimeSpan(
      key: key,
      title: key,
      day: day,
      start: DateTime(2026, 11, 2, fromH),
      end: DateTime(2026, 11, 2, toH),
    );
    final windows = focusTimeWindows(
      settings: const FocusLockSettings(on: true, times: {'study', 'early'}),
      spans: [span('work', 11, 12), span('study', 14, 16), span('early', 6, 8)],
      now: now,
    );
    expect(windows.map((w) => w.id), ['study@2026-11-02']);
    expect(windows.single.toJson()['source'], '');
  });

  test('salah lock pause skips the paused days', () {
    final day = DateTime(2026, 11, 2);
    final next = DateTime(2026, 11, 3);
    final settings = const SalahLockSettings(on: true).pausedThrough(day);
    expect(settings.isPausedOn(day), isTrue);
    expect(settings.isPausedOn(next), isFalse);
    final back = SalahLockSettings.decode(settings.encode());
    expect(back.pausedUntil, '2026-11-02');
    expect(back.pausedThrough(null).pausedUntil, isNull);

    Map<String, DateTime> starts(DateTime d) => {
      for (final p in salahLockPrayers) p: DateTime(d.year, d.month, d.day, 12),
    };
    final windows = salahLockWindows(
      settings: back,
      days: [day, next],
      starts: {day: starts(day), next: starts(next)},
      jamaah: const {},
      marked: const {},
      now: DateTime(2026, 11, 1),
    );
    expect(windows.every((w) => w.dayKey == '2026-11-03'), isTrue);
    expect(windows, hasLength(5));
  });
}
