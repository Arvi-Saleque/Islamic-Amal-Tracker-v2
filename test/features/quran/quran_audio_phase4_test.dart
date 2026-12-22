import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_player.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio_playback.dart';

import 'quran_audio_fakes.dart';

/// Phase 4: repeats, pauses, speed and the sleep timer on the fake engine
/// (docs/notes/quran-audio-phase4.md).

class FakeTimers {
  DateTime now = DateTime(2026, 12, 22, 8);
  final timers = <_FakeTimer>[];

  Timer call(Duration after, void Function() callback) {
    final t = _FakeTimer(now.add(after), callback);
    timers.add(t);
    return t;
  }

  /// Moves the clock and fires what is due.
  void elapse(Duration d) {
    now = now.add(d);
    for (final t in [...timers]) {
      if (t.isActive && !t.at.isAfter(now)) {
        t.fire();
      }
    }
  }

  int get active => timers.where((t) => t.isActive).length;
}

class _FakeTimer implements Timer {
  _FakeTimer(this.at, this.callback);

  final DateTime at;
  final void Function() callback;
  bool _active = true;

  void fire() {
    if (!_active) return;
    _active = false;
    callback();
  }

  @override
  void cancel() => _active = false;

  @override
  bool get isActive => _active;

  @override
  int get tick => 0;
}

late FakeEngine engine;
late FakeTimers timers;
late QuranAudioController c;

QuranAudioController controller() {
  engine = FakeEngine();
  timers = FakeTimers();
  return QuranAudioController(
    engine,
    now: () => timers.now,
    timer: timers.call,
  );
}

/// The ayah (or "b2" for surah 2's bismillah) now playing.
String now() {
  final clip = c.value.clip!;
  return clip.isBismillah ? 'b${clip.ref.surah}' : '${clip.ref}';
}

/// The engine finishes what it holds; returns what plays next.
Future<String> finish() async {
  engine.complete();
  await pumpEventQueue();
  return c.value.status == QuranAudioStatus.ended ? 'end' : now();
}

/// Plays through to the end (or [max] steps), skipping pauses.
Future<List<String>> playAll({int max = 60}) async {
  final heard = <String>[now()];
  for (var i = 0; i < max; i++) {
    final next = await finish();
    if (c.value.inGap) continue; // the pause ended at the next finish()
    if (next == 'end') break;
    heard.add(next);
  }
  return heard;
}

void main() {
  setUp(() => c = controller());
  tearDown(() => c.dispose());

  group('repeats', () {
    test(
      'each ayah 3 times, one file loaded per ayah, nothing past the range',
      () async {
        await c.setOptions(const QuranPlaybackOptions(ayahPlays: 3));
        await c.start(plan(2, 30, 2, 31));
        expect(engine.loads.single.items, hasLength(1));
        expect(await playAll(), [
          '2:30', '2:30', '2:30', '2:31', '2:31', '2:31', //
        ]);
        expect(c.value.status, QuranAudioStatus.ended);
        // Repeats replay the loaded file: one load per ayah, never a list
        // with copies.
        expect(engine.loads, hasLength(2));
        expect(engine.loads.every((l) => l.items.length == 1), isTrue);
        expect(engine.calls.where((x) => x == 'seek 0s'), hasLength(4));
      },
    );

    test('ayah ×2 and range ×2 together', () async {
      await c.setOptions(
        const QuranPlaybackOptions(ayahPlays: 2, rangePlays: 2),
      );
      await c.start(plan(2, 30, 2, 31));
      final heard = <String>[now()];
      final cycles = <int>[c.value.rangeCycle];
      for (var i = 0; i < 20; i++) {
        final n = await finish();
        if (n == 'end') break;
        heard.add(n);
        cycles.add(c.value.rangeCycle);
      }
      expect(heard, [
        '2:30', '2:30', '2:31', '2:31', //
        '2:30', '2:30', '2:31', '2:31',
      ]);
      expect(cycles, [1, 1, 1, 1, 2, 2, 2, 2]);
      expect(c.value.status, QuranAudioStatus.ended);
    });

    test('the bismillah is recited once, not with each repeat', () async {
      await c.setOptions(
        const QuranPlaybackOptions(ayahPlays: 2, rangePlays: 2),
      );
      await c.start(plan(2, 1, 2, 2));
      expect(await playAll(), [
        'b2', '2:1', '2:1', '2:2', '2:2', //
        'b2', '2:1', '2:1', '2:2', '2:2',
      ]);
    });

    test('range ×3 without ayah repeats keeps one playlist per pass', () async {
      await c.setOptions(const QuranPlaybackOptions(rangePlays: 3));
      await c.start(plan(2, 30, 2, 32));
      for (var pass = 1; pass <= 3; pass++) {
        expect(c.value.rangeCycle, pass);
        expect(engine.loads.last.items, hasLength(3));
        engine.index.add(2);
        engine.complete();
        await pumpEventQueue();
      }
      expect(engine.loads, hasLength(3));
      expect(c.value.status, QuranAudioStatus.ended);
    });

    test('infinite ayah repeat waits for Next', () async {
      await c.setOptions(const QuranPlaybackOptions(ayahPlays: 0));
      await c.start(plan(2, 30, 2, 31));
      for (var i = 0; i < 25; i++) {
        expect(await finish(), '2:30');
      }
      expect(c.value.ayahPlay, 26);
      await c.next();
      expect(now(), '2:31');
      expect(c.value.ayahPlay, 1);
    });

    test('infinite range repeat goes round and round', () async {
      await c.setOptions(const QuranPlaybackOptions(rangePlays: 0));
      await c.start(plan(2, 30, 2, 30));
      for (var i = 0; i < 5; i++) {
        engine.complete();
        await pumpEventQueue();
      }
      expect(c.value.rangeCycle, 6);
      expect(c.value.status, isNot(QuranAudioStatus.ended));
    });

    test(
      'Next on the last ayah starts the next pass only if one is left',
      () async {
        await c.setOptions(
          const QuranPlaybackOptions(ayahPlays: 2, rangePlays: 2),
        );
        await c.start(plan(2, 30, 2, 31));
        await c.next();
        expect(now(), '2:31');
        await c.next();
        expect(now(), '2:30');
        expect(c.value.rangeCycle, 2);
        await c.next();
        final loads = engine.loads.length;
        await c.next(); // last ayah of the last pass: nothing
        expect(engine.loads.length, loads);
        expect(now(), '2:31');
        await c.previous();
        expect(now(), '2:30');
        expect(c.value.ayahPlay, 1);
      },
    );
  });

  group('pauses', () {
    test(
      'a fixed pause between repeats and ayahs, none after the end',
      () async {
        await c.setOptions(
          const QuranPlaybackOptions(ayahPlays: 2, gap: QuranGapMode.s3),
        );
        await c.start(plan(2, 30, 2, 31));
        await finish();
        expect(c.value.inGap, isTrue);
        expect(c.value.gapLeft, const Duration(seconds: 3));
        expect(engine.gaps.last, const Duration(seconds: 3));
        await finish(); // pause over
        expect(c.value.inGap, isFalse);
        expect(now(), '2:30');
        expect(c.value.ayahPlay, 2);
        await finish();
        await finish();
        expect(now(), '2:31');
        await finish();
        await finish();
        expect(c.value.ayahPlay, 2);
        final gaps = engine.gaps.length;
        expect(await finish(), 'end');
        expect(engine.gaps.length, gaps); // no silence after the last one
        expect(gaps, 3);
      },
    );

    test('the pause is counted in wall time at any speed', () async {
      await c.setOptions(
        const QuranPlaybackOptions(gap: QuranGapMode.s2, speed: 1.5),
      );
      await c.start(plan(2, 30, 2, 31));
      expect(engine.speed, 1.5);
      await finish();
      // 2 s of silence at 1.5x is 3 s of media.
      expect(engine.gaps.last, const Duration(seconds: 3));
      expect(c.value.gapLeft, const Duration(seconds: 2));
      engine.positions.add(const Duration(milliseconds: 1500));
      expect(c.value.gapLeft, const Duration(seconds: 1));
    });

    test('the adaptive pause is as long as the ayah took', () async {
      await c.setOptions(
        const QuranPlaybackOptions(gap: QuranGapMode.adaptive, speed: 1.25),
      );
      await c.start(plan(2, 30, 2, 31));
      engine.durations.add(const Duration(seconds: 10));
      await finish();
      // 10 s of audio at 1.25x took 8 s; the pause is 8 s of silence.
      expect(c.value.gapLeft, const Duration(seconds: 8));
      expect(engine.gaps.last, const Duration(seconds: 10));
    });

    test('no pause after the bismillah file', () async {
      await c.setOptions(const QuranPlaybackOptions(gap: QuranGapMode.s5));
      await c.start(plan(2, 1, 2, 1));
      expect(now(), 'b2');
      expect(await finish(), '2:1');
      expect(c.value.inGap, isFalse);
      expect(await finish(), 'end');
      expect(engine.gaps, isEmpty);
    });

    test('Next during a pause goes straight on', () async {
      await c.setOptions(const QuranPlaybackOptions(gap: QuranGapMode.s10));
      await c.start(plan(2, 30, 2, 32));
      await finish();
      expect(c.value.inGap, isTrue);
      await c.next();
      expect(c.value.inGap, isFalse);
      expect(now(), '2:31');
      // The old pause finishing late changes nothing.
      expect(await finish(), '2:31');
      expect(c.value.inGap, isTrue);
    });

    test(
      'a call during a pause holds it; it never goes on by itself',
      () async {
        await c.setOptions(const QuranPlaybackOptions(gap: QuranGapMode.s5));
        await c.start(plan(2, 30, 2, 31));
        await finish();
        await c.onInterruption(QuranInterruption.pauseBegin);
        expect(c.value.status, QuranAudioStatus.paused);
        await c.onInterruption(QuranInterruption.pauseEnd);
        expect(engine.calls.last, 'pause');
        expect(c.value.status, QuranAudioStatus.paused);
      },
    );

    test(
      'without silence support the pause is timed, held and resumed',
      () async {
        c.dispose();
        c = controller();
        engine.gapSupport = false;
        await c.setOptions(const QuranPlaybackOptions(gap: QuranGapMode.s5));
        await c.start(plan(2, 30, 2, 31));
        await finish();
        expect(c.value.inGap, isTrue);
        timers.elapse(const Duration(seconds: 2));
        await c.onInterruption(QuranInterruption.pauseBegin);
        expect(c.value.gapLeft, const Duration(seconds: 3));
        timers.elapse(const Duration(seconds: 10));
        await pumpEventQueue();
        expect(c.value.inGap, isTrue); // held
        await c.playPause();
        timers.elapse(const Duration(seconds: 3));
        await pumpEventQueue();
        expect(now(), '2:31');
      },
    );

    test('stop drops a pause in progress', () async {
      c.dispose();
      c = controller();
      engine.gapSupport = false;
      await c.setOptions(const QuranPlaybackOptions(gap: QuranGapMode.s5));
      await c.start(plan(2, 30, 2, 31));
      await finish();
      await c.stop();
      final loads = engine.loads.length;
      timers.elapse(const Duration(seconds: 10));
      await pumpEventQueue();
      expect(engine.loads.length, loads);
      expect(c.value.status, QuranAudioStatus.idle);
    });
  });

  group('speed', () {
    test('defaults to 1x and changes without reloading', () async {
      await c.start(plan(2, 30, 2, 31));
      expect(engine.speed, 1);
      await c.setOptions(const QuranPlaybackOptions(speed: 0.75));
      expect(engine.speed, 0.75);
      expect(engine.loads, hasLength(1));
    });

    test(
      'turning repeats on mid-ayah reloads it alone at the same place',
      () async {
        await c.start(plan(2, 30, 2, 32));
        engine.index.add(1);
        engine.pos = const Duration(seconds: 4);
        await c.setOptions(const QuranPlaybackOptions(ayahPlays: 2));
        expect(engine.loads.last.items, hasLength(1));
        expect(engine.loads.last.pos, const Duration(seconds: 4));
        expect(now(), '2:31');
      },
    );
  });

  group('sleep timer', () {
    test('pauses at the time and never resumes by itself', () async {
      await c.start(plan(2, 30, 2, 40));
      c.setSleepTimer(const QuranSleepTimer.after(Duration(minutes: 15)));
      expect(c.value.sleepEndsAt, timers.now.add(const Duration(minutes: 15)));
      timers.elapse(const Duration(minutes: 15));
      await pumpEventQueue();
      expect(c.value.status, QuranAudioStatus.paused);
      expect(c.value.pauseReason, QuranPauseReason.sleepTimer);
      expect(c.value.sleep, isNull);
      expect(engine.calls.last, 'pause');
    });

    test('finishes the ayah first, even with infinite repeat', () async {
      await c.setOptions(const QuranPlaybackOptions(ayahPlays: 0));
      await c.start(plan(2, 30, 2, 31));
      c.setSleepTimer(
        const QuranSleepTimer.after(Duration(minutes: 30), finishAyah: true),
      );
      timers.elapse(const Duration(minutes: 30));
      await pumpEventQueue();
      expect(c.value.sleepFinishing, isTrue);
      expect(c.value.status, isNot(QuranAudioStatus.paused));
      await finish();
      expect(c.value.status, QuranAudioStatus.paused);
      expect(c.value.pauseReason, QuranPauseReason.sleepTimer);
      // Ready on the next recitation, not playing.
      expect(engine.calls.last, isNot('play'));
      final plays = engine.calls.where((x) => x == 'play').length;
      await finish();
      expect(engine.calls.where((x) => x == 'play').length, plays);
    });

    test(
      'finishing the ayah in normal playback stops before the next one',
      () async {
        await c.start(plan(2, 30, 2, 33));
        engine.index.add(1);
        engine.pos = const Duration(seconds: 7);
        c.setSleepTimer(
          const QuranSleepTimer.after(Duration(minutes: 45), finishAyah: true),
        );
        timers.elapse(const Duration(minutes: 45));
        await pumpEventQueue();
        // 2:31 alone, from where it was.
        expect(engine.loads.last.items, hasLength(1));
        expect(engine.loads.last.pos, const Duration(seconds: 7));
        await finish();
        expect(c.value.status, QuranAudioStatus.paused);
        expect(now(), '2:32');
      },
    );

    test('end of range stops even with infinite range repeat', () async {
      await c.setOptions(const QuranPlaybackOptions(rangePlays: 0));
      await c.start(plan(2, 30, 2, 31));
      c.setSleepTimer(const QuranSleepTimer.endOfRange());
      engine.index.add(1);
      engine.complete();
      await pumpEventQueue();
      expect(c.value.status, QuranAudioStatus.ended);
      expect(engine.loads, hasLength(1));
    });

    test('a replaced or cancelled timer does nothing', () async {
      await c.start(plan(2, 30, 2, 40));
      c.setSleepTimer(const QuranSleepTimer.after(Duration(minutes: 15)));
      c.setSleepTimer(const QuranSleepTimer.after(Duration(minutes: 60)));
      timers.elapse(const Duration(minutes: 20));
      await pumpEventQueue();
      expect(c.value.status, isNot(QuranAudioStatus.paused));
      c.setSleepTimer(null);
      timers.elapse(const Duration(minutes: 60));
      await pumpEventQueue();
      expect(c.value.status, isNot(QuranAudioStatus.paused));
      expect(timers.active, 0);
    });

    test('time up while already paused only clears the timer', () async {
      await c.start(plan(2, 30, 2, 40));
      await c.playPause();
      c.setSleepTimer(const QuranSleepTimer.after(Duration(minutes: 15)));
      timers.elapse(const Duration(minutes: 15));
      await pumpEventQueue();
      expect(c.value.sleep, isNull);
      expect(c.value.pauseReason, QuranPauseReason.none);
    });
  });

  group('correctness', () {
    test(
      'a missing ayah stops with an error during repeats; no skipping',
      () async {
        await c.setOptions(const QuranPlaybackOptions(ayahPlays: 2));
        final p = plan(2, 30, 2, 31);
        await c.start(p);
        await finish();
        await finish(); // on to 2:31
        expect(now(), '2:31');
        for (var i = 0; i < p.clips[1].candidates.length; i++) {
          engine.errors.add((index: 0, message: 'offline'));
          await pumpEventQueue();
        }
        expect(c.value.status, QuranAudioStatus.error);
        expect(now(), '2:31');
        expect(c.value.skipped, isEmpty);
      },
    );

    test('repeats of a file on the phone reuse it without reloading', () async {
      final local = plan(2, 30, 2, 30).withClips([
        QuranAudioClip(
          ref: plan(2, 30, 2, 30).clips.single.ref,
          candidates: [
            QuranAudioCandidate(
              QuranAudioCandidate.downloadSourceId,
              Uri.file('/data/quran/002030.mp3'),
            ),
          ],
        ),
      ]);
      await c.setOptions(const QuranPlaybackOptions(ayahPlays: 5));
      await c.start(local);
      for (var i = 0; i < 4; i++) {
        await finish();
      }
      expect(c.value.ayahPlay, 5);
      expect(engine.loads, hasLength(1));
      expect(engine.lastUrls.single, startsWith('file://'));
    });

    test('a range is played exactly, first to last', () async {
      await c.setOptions(const QuranPlaybackOptions(gap: QuranGapMode.s2));
      await c.start(plan(1, 6, 2, 2));
      expect(await playAll(), ['1:6', '1:7', 'b2', '2:1', '2:2']);
    });

    test('a completion reported twice is handled once', () async {
      await c.setOptions(const QuranPlaybackOptions(ayahPlays: 3));
      await c.start(plan(2, 30, 2, 31));
      engine.complete();
      // just_audio also reports playing while it is still completed.
      engine.playing.add(true);
      await pumpEventQueue();
      expect(c.value.ayahPlay, 2);
    });
  });
}
