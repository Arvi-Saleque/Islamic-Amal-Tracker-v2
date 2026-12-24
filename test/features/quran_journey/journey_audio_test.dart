import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_player.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/application/journey_audio.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/application/journey_controller.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/data/journey_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/domain/journey_active_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/domain/journey_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../quran/quran_audio_fakes.dart';

/// Daily Quran Journey J3: listening on the one shared player.
void main() {
  group('tracker', () {
    JourneyAudioSnapshot snap({
      QuranAudioStatus status = QuranAudioStatus.playing,
      int index = 0,
      int posMs = 0,
      int? durMs = 8000,
      Set<int> heard = const {},
      Set<int> skipped = const {},
      bool inGap = false,
      QuranPauseReason reason = QuranPauseReason.none,
      int atMs = 0,
    }) => JourneyAudioSnapshot(
      status: status,
      index: index,
      position: Duration(milliseconds: posMs),
      duration: durMs == null ? null : Duration(milliseconds: durMs),
      heard: heard,
      skipped: skipped,
      inGap: inGap,
      pauseReason: reason,
      at: Duration(milliseconds: atMs),
    );

    test('activity follows the player', () {
      final t = JourneyAudioTracker();
      const a = JourneyActivity();
      expect(t.activity(a, snap()).audioPlaying, isTrue);
      expect(t.activity(a, snap(inGap: true)).audioPlaying, isFalse);
      expect(
        t.activity(a, snap(status: QuranAudioStatus.buffering)).audioBuffering,
        isTrue,
      );
      expect(
        t
            .activity(
              a,
              snap(
                status: QuranAudioStatus.paused,
                reason: QuranPauseReason.interruption,
              ),
            )
            .inCall,
        isTrue,
      );
    });

    test('heard clips come once, with their length', () {
      final t = JourneyAudioTracker();
      expect(t.update(snap()), isEmpty);
      final first = t.update(snap(index: 1, heard: {0}, atMs: 8000));
      expect(first.single.clip, 0);
      expect(first.single.seconds, 8.0);
      expect(first.single.clean, isTrue);
      expect(t.update(snap(index: 1, heard: {0}, atMs: 9000)), isEmpty);
    });

    test('a jump forward inside an ayah keeps it from counting', () {
      final t = JourneyAudioTracker();
      t.update(snap(posMs: 1000, atMs: 1000));
      t.update(snap(posMs: 7000, atMs: 2000)); // 6 s of audio in 1 s
      final h = t.update(snap(index: 1, heard: {0}, atMs: 3000));
      expect(h.single.clean, isFalse);
      expect(h.single.seconds, isNull);
    });

    test('clips heard before watching began are not this session\'s', () {
      final t = JourneyAudioTracker()..ignoreHeard({0, 1});
      expect(t.update(snap(index: 3, heard: {0, 1, 2})).single.clip, 2);
    });
  });

  group('with the player', () {
    late FakeEngine engine;
    late FakeHost host;
    late MemoryJourneyKeyValue kv;
    late Duration mono;
    late DateTime wall;

    ProviderContainer make() {
      final c = ProviderContainer(
        overrides: [
          quranDataProvider.overrideWith((ref) async => quran),
          quranAudioHostProvider.overrideWithValue(host),
          noAudioFiles,
          journeyStoreProvider.overrideWith(
            (ref) => JourneyStore(kv, accountId: () async => 'a'),
          ),
          journeyClockProvider.overrideWithValue(() => wall),
          journeyMonotonicProvider.overrideWithValue(() => mono),
          journeyTranslationLookupProvider.overrideWithValue(null),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    void advance(int seconds) {
      mono += Duration(seconds: seconds);
      wall = wall.add(Duration(seconds: seconds));
    }

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      engine = FakeEngine();
      host = FakeHost(engine);
      kv = MemoryJourneyKeyValue();
      mono = Duration.zero;
      wall = DateTime(2026, 12, 24, 6);
    });

    Future<(ProviderContainer, JourneyController, JourneyAudio)> journeyAt(
      int surah, {
      int minutes = 3,
    }) async {
      final c = make();
      final ctl = c.read(journeyControllerProvider.notifier);
      await ctl.load();
      await ctl.createJourney(
        scope: JourneyScope.surah,
        number: surah,
        minutes: minutes,
        mode: JourneyMode.listenAlong,
      );
      return (c, ctl, c.read(journeyAudioProvider.notifier));
    }

    test(
      'recites from the journey\'s place; heard ayahs count in order',
      () async {
        final (c, ctl, audio) = await journeyAt(67);
        expect(await audio.listen(bangla: true), JourneyListenResult.started);
        final s = host.current!.value;
        expect(s.plan!.range!.start, const QuranRef(67, 1));
        expect(s.clip!.ref, const QuranRef(67, 1));
        expect(engine.loads, hasLength(1));
        await engine.play();
        advance(20);
        engine.index.add(s.index + 1); // 67:1 heard to its end
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        final live = c.read(journeyControllerProvider).live!;
        expect(live.confirmedTo, const QuranRef(67, 1));
        expect(c.read(journeyAudioProvider).lastHeard, const QuranRef(67, 1));
        await ctl.finish();
        final j = c.read(journeyControllerProvider).journey!;
        expect(j.position, const QuranRef(67, 2));
        expect(j.days.values.single.alongSeconds, 20);
        expect(j.days.values.single.readSeconds, 0, reason: 'heard, not read');
      },
    );

    test('a jumped-over ayah stops what comes after from counting', () async {
      final (c, _, audio) = await journeyAt(67);
      await audio.listen(bangla: true);
      final first = host.current!.value.index;
      await engine.play();
      await host.current!.next(); // 67:1 jumped over
      engine.index.add(first + 1);
      engine.index.add(first + 2); // 67:2 heard
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(journeyControllerProvider).live!.confirmedTo, isNull);
    });

    test(
      'something else on the player is not replaced without a yes',
      () async {
        final (c, _, audio) = await journeyAt(67);
        final other = await host.obtain(const QuranAudioLabels(bangla: true));
        await other.start(plan(2, 255, 2, 257));
        expect(await audio.listen(bangla: true), JourneyListenResult.conflict);
        expect(c.read(journeyControllerProvider).live, isNull);
        expect(host.current!.value.plan!.range!.start, const QuranRef(2, 255));
        expect(
          await audio.listen(bangla: true, force: true),
          JourneyListenResult.started,
        );
        expect(host.current!.value.plan!.range!.start, const QuranRef(67, 1));
        expect(host.obtained, 2, reason: 'the same player both times');
      },
    );

    test(
      'another playback taking the player stops the journey counting',
      () async {
        final (c, ctl, audio) = await journeyAt(67);
        await audio.listen(bangla: true);
        await engine.play();
        advance(10);
        await host.current!.start(plan(1, 1, 1, 7));
        expect(c.read(journeyAudioProvider).takenOver, isTrue);
        advance(60);
        await ctl.finish();
        expect(
          c
              .read(journeyControllerProvider)
              .journey!
              .days
              .values
              .single
              .alongSeconds,
          10,
        );
      },
    );

    test('a reading session must finish before listening', () async {
      final (c, ctl, audio) = await journeyAt(67);
      await ctl.start(mode: JourneyMode.read);
      expect(
        await audio.listen(bangla: true),
        JourneyListenResult.otherSession,
      );
      expect(c.read(journeyControllerProvider).live!.mode, JourneyMode.read);
    });

    test('stops at the ayah\'s end once the target is reached', () async {
      final (c, _, audio) = await journeyAt(112, minutes: 1);
      await audio.listen(bangla: true);
      final first = host.current!.value.index;
      await engine.play();
      advance(70); // past the 1-minute target during 112:1
      engine.index.add(first + 1);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(journeyAudioProvider).stoppedAtTarget, isTrue);
      expect(engine.calls, contains('pause'));
      expect(
        c.read(journeyControllerProvider).live!.confirmedTo,
        const QuranRef(112, 1),
      );
      await audio.extendAndContinue();
      expect(c.read(journeyControllerProvider).live!.extended, isTrue);
      expect(engine.calls.last, 'play');
    });

    test('a call pauses the count; nothing restarts by itself', () async {
      final (c, ctl, audio) = await journeyAt(67);
      await audio.listen(bangla: true);
      await engine.play();
      advance(15);
      await host.current!.onInterruption(QuranInterruption.pauseBegin);
      advance(120);
      await host.current!.onInterruption(QuranInterruption.pauseEnd);
      advance(30);
      expect(host.current!.value.status, QuranAudioStatus.paused);
      await ctl.finish();
      expect(
        c
            .read(journeyControllerProvider)
            .journey!
            .days
            .values
            .single
            .alongSeconds,
        15,
      );
    });
  });
}
