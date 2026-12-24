import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_reading_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/application/journey_controller.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/data/journey_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/domain/journey_active_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/domain/journey_completion.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/domain/journey_engine.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/domain/journey_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/domain/journey_pace.dart';

import '../quran/quran_audio_fakes.dart' show quran;
import '../quran/quran_fixture.dart';

/// Daily Quran Journey J2: pace learning, estimates, active time and the
/// target at an ayah's end.
void main() {
  Duration s(int seconds) => Duration(seconds: seconds);

  group('pace', () {
    test('defaults until learned; the first sessions count most', () {
      var m = const JourneyPaceModel();
      expect(
        m.secondsPerWord(JourneyPaceKind.arabic),
        journeyDefaultArabicSecondsPerWord,
      );
      expect(
        m.confidenceOf(JourneyPaceKind.arabic),
        JourneyPaceConfidence.starting,
      );
      const sample = JourneyPaceSample(
        kind: JourneyPaceKind.arabic,
        seconds: 120,
        arabicWords: 100,
        ayahs: 8,
      );
      m = m.learn(sample);
      expect(m.secondsPerWord(JourneyPaceKind.arabic), closeTo(1.2, 1e-9));
      m = m.learn(
        const JourneyPaceSample(
          kind: JourneyPaceKind.arabic,
          seconds: 60,
          arabicWords: 100,
          ayahs: 8,
        ),
      );
      expect(m.secondsPerWord(JourneyPaceKind.arabic), closeTo(0.9, 1e-9));
      m = m.learn(sample);
      expect(
        m.confidenceOf(JourneyPaceKind.arabic),
        JourneyPaceConfidence.learned,
      );
      // Other kinds are untouched.
      expect(
        m.secondsPerWord(JourneyPaceKind.listen),
        journeyDefaultRecitationSecondsPerWord,
      );
    });

    test('untrustworthy sessions are not learned', () {
      const base = JourneyPaceModel();
      for (final bad in [
        const JourneyPaceSample(
          kind: JourneyPaceKind.arabic,
          seconds: 10,
          arabicWords: 30,
          ayahs: 3,
        ),
        const JourneyPaceSample(
          kind: JourneyPaceKind.arabic,
          seconds: 20,
          arabicWords: 200,
          ayahs: 9,
        ),
        const JourneyPaceSample(
          kind: JourneyPaceKind.arabic,
          seconds: 900,
          arabicWords: 40,
          ayahs: 3,
        ),
        const JourneyPaceSample(
          kind: JourneyPaceKind.arabic,
          seconds: 120,
          arabicWords: 100,
          ayahs: 8,
          tags: ['background'],
        ),
        const JourneyPaceSample(
          kind: JourneyPaceKind.listen,
          seconds: 120,
          arabicWords: 100,
          ayahs: 8,
          tags: ['buffering'],
        ),
      ]) {
        expect(bad.isValid, isFalse);
        expect(identical(base.learn(bad), base), isTrue);
      }
    });

    test(
      'the meaning\'s share is taken out of an Arabic + meaning session',
      () {
        const sample = JourneyPaceSample(
          kind: JourneyPaceKind.arabicTranslation,
          seconds: 200,
          arabicWords: 100,
          translationWords: 160,
          ayahs: 8,
        );
        final m = const JourneyPaceModel().learn(sample);
        // 200 s - 160 words × 0.5 s = 120 s for 100 Arabic words.
        expect(
          m.secondsPerWord(JourneyPaceKind.arabicTranslation),
          closeTo(1.2, 1e-9),
        );
      },
    );

    test('recitation pace per reciter comes first for listening', () {
      final m = const JourneyPaceModel().learnRecitation('alafasy', 10, 8);
      expect(
        m.secondsPerWord(JourneyPaceKind.listen, reciterId: 'alafasy'),
        closeTo(0.8, 1e-9),
      );
      expect(
        m.secondsPerWord(JourneyPaceKind.listen, reciterId: 'husary'),
        journeyDefaultRecitationSecondsPerWord,
      );
      expect(identical(m.learnRecitation('x', 2, 5), m), isTrue);
    });

    test('round trip', () {
      final m = const JourneyPaceModel()
          .learn(
            const JourneyPaceSample(
              kind: JourneyPaceKind.listenAlong,
              seconds: 150,
              arabicWords: 100,
              ayahs: 7,
            ),
          )
          .learnRecitation('alafasy', 10, 9);
      final back = JourneyPaceModel.decode(m.encode());
      expect(
        back.secondsPerWord(JourneyPaceKind.listenAlong),
        m.secondsPerWord(JourneyPaceKind.listenAlong),
      );
      expect(back.recitationByReciter['alafasy']!.samples, 1);
    });
  });

  group('estimates', () {
    final data = quran;
    final baqara = journeyRangeFor(data, JourneyScope.surah, number: 2);

    test('whole ayahs only, the last one finished', () {
      final e = journeyEstimate(
        data: data,
        range: baqara,
        from: const QuranRef(2, 255),
        targetSeconds: 30,
        model: const JourneyPaceModel(),
        kind: JourneyPaceKind.arabic,
      );
      // Ayat al-Kursi is longer than 30 s; it is still finished whole.
      expect(e.ayahs, 1);
      expect(e.end, const QuranRef(2, 255));
      expect(e.seconds, greaterThan(30));
      expect(e.lowAyahs, 1);
      expect(e.highAyahs, greaterThanOrEqualTo(e.ayahs));
      expect(e.confidence, JourneyPaceConfidence.starting);
    });

    test('short ayahs: more of them; the band narrows when learned', () {
      final ikhlas = journeyRangeFor(data, JourneyScope.surah, number: 87);
      final e = journeyEstimate(
        data: data,
        range: journeyRangeFor(data, JourneyScope.wholeQuran),
        from: ikhlas.start,
        targetSeconds: 180,
        model: const JourneyPaceModel(),
        kind: JourneyPaceKind.arabic,
      );
      expect(e.ayahs, greaterThan(10));
      expect(e.lowAyahs, lessThan(e.ayahs));
      expect(e.highAyahs, greaterThan(e.ayahs));
      var learned = const JourneyPaceModel();
      for (var i = 0; i < 3; i++) {
        learned = learned.learn(
          const JourneyPaceSample(
            kind: JourneyPaceKind.arabic,
            seconds: 92,
            arabicWords: 100,
            ayahs: 8,
          ),
        );
      }
      final l = journeyEstimate(
        data: data,
        range: journeyRangeFor(data, JourneyScope.wholeQuran),
        from: ikhlas.start,
        targetSeconds: 180,
        model: learned,
        kind: JourneyPaceKind.arabic,
      );
      expect(l.highAyahs - l.lowAyahs, lessThan(e.highAyahs - e.lowAyahs));
    });

    test('a range shorter than the target says so', () {
      final kawthar = journeyRangeFor(data, JourneyScope.surah, number: 108);
      final e = journeyEstimate(
        data: data,
        range: kawthar,
        from: kawthar.start,
        targetSeconds: 300,
        model: const JourneyPaceModel(),
        kind: JourneyPaceKind.listen,
      );
      expect(e.ayahs, 3);
      expect(e.reachesRangeEnd, isTrue);
    });

    test('the whole Quran at the default pace and its end date', () {
      final whole = journeyRangeFor(data, JourneyScope.wholeQuran);
      final left = journeySecondsToEnd(
        data: data,
        range: whole,
        from: whole.start,
        model: const JourneyPaceModel(),
        kind: JourneyPaceKind.arabic,
      );
      final words = quranWordsBetween(data, 0, data.ayahCount - 1);
      expect(
        left,
        closeTo(words * journeyDefaultArabicSecondsPerWord, words * 0.2),
      );
      final f = journeyFinishEstimate(
        secondsLeft: left,
        dailySeconds: 600,
        today: DateTime(2026, 12, 24, 9),
      );
      expect(f.days, greaterThan(100));
      expect(f.rounded().unit, 'months');
      final soon = journeyFinishEstimate(
        secondsLeft: 500,
        dailySeconds: 180,
        today: DateTime(2026, 12, 24, 9),
        doneToday: 60,
      );
      // 120 s today, then 380 s = 3 more days.
      expect(soon.days, 4);
      expect(soon.date, DateTime(2026, 12, 27));
      expect(soon.rounded(), (unit: 'days', amount: 4));
    });
  });

  group('active time', () {
    test('reading counts only on screen and asks after the quiet limit', () {
      final c = JourneyActiveClock(
        mode: JourneyMode.read,
        now: Duration.zero,
        quietLimitSeconds: 60,
      );
      expect(c.take(s(40)), 40);
      c.update(s(40), const JourneyActivity(appInFront: false));
      expect(c.take(s(100)), 0, reason: 'app in the background');
      expect(c.tags, contains('background'));
      c.update(s(100), const JourneyActivity());
      // Quiet restarts on return: 50 s count, then 30 held.
      expect(c.take(s(150)), 50);
      expect(c.asking, isFalse);
      expect(c.take(s(190)), 10);
      expect(c.asking, isTrue);
      expect(c.heldSeconds, 30);
      c.answer(s(190), stillReading: true);
      expect(c.take(s(190)), 30);
      // Next time, "no": the quiet time is dropped.
      expect(c.take(s(260)), 60);
      c.answer(s(300), stillReading: false);
      expect(c.take(s(300)), 0);
      expect(c.tags, contains('inactivity'));
    });

    test('a touch keeps it going', () {
      final c = JourneyActiveClock(
        mode: JourneyMode.readTranslation,
        now: Duration.zero,
        quietLimitSeconds: 60,
      );
      for (var t = 50; t <= 300; t += 50) {
        c.touch(s(t));
      }
      expect(c.take(s(300)), 300);
      expect(c.asking, isFalse);
    });

    test(
      'listening counts while audio plays, screen off too, not buffering',
      () {
        final c = JourneyActiveClock(
          mode: JourneyMode.listen,
          now: Duration.zero,
        );
        c.update(Duration.zero, const JourneyActivity(audioPlaying: true));
        c.update(
          s(30),
          const JourneyActivity(
            audioPlaying: true,
            screenOn: false,
            appInFront: false,
          ),
        );
        c.update(
          s(60),
          const JourneyActivity(audioPlaying: true, audioBuffering: true),
        );
        c.update(s(70), const JourneyActivity(audioPlaying: true));
        c.update(s(80), const JourneyActivity(audioPlaying: false));
        expect(c.take(s(500)), 70);
        expect(c.tags, contains('buffering'));
        expect(c.asking, isFalse, reason: 'no quiet check when listening');
      },
    );

    test('a call or a pause stops everything', () {
      final c = JourneyActiveClock(
        mode: JourneyMode.listenAlong,
        now: Duration.zero,
      );
      c.update(Duration.zero, const JourneyActivity(audioPlaying: true));
      c.update(s(10), const JourneyActivity(audioPlaying: true, inCall: true));
      c.update(
        s(70),
        const JourneyActivity(audioPlaying: true, sessionPaused: true),
      );
      expect(c.take(s(100)), 10);
      expect(c.tags, contains('call'));
    });

    test('the quiet limit grows with a long ayah', () {
      expect(journeyQuietLimit(20), journeyDefaultQuietSeconds);
      expect(journeyQuietLimit(80), 160);
      expect(journeyQuietLimit(1000), journeyMaxQuietSeconds);
      expect(journeyQuietLimit(5, base: 10), journeyMinQuietSeconds);
    });

    test('many moves in a few seconds is skimming', () {
      final w = JourneyNavigationWatch();
      var rapid = false;
      for (var i = 0; i < 8; i++) {
        rapid = w.record(Duration(milliseconds: i * 500));
      }
      expect(rapid, isTrue);
      expect(JourneyNavigationWatch().record(Duration.zero), isFalse);
    });
  });

  group('at an ayah\'s end', () {
    test('reading shows "target reached" once, never stops', () {
      expect(
        journeyAtAyahEnd(
          mode: JourneyMode.read,
          targetReached: false,
          extended: false,
          alreadyShown: false,
        ),
        JourneyBoundaryAction.carryOn,
      );
      expect(
        journeyAtAyahEnd(
          mode: JourneyMode.read,
          targetReached: true,
          extended: false,
          alreadyShown: false,
        ),
        JourneyBoundaryAction.showTargetReached,
      );
      expect(
        journeyAtAyahEnd(
          mode: JourneyMode.read,
          targetReached: true,
          extended: false,
          alreadyShown: true,
        ),
        JourneyBoundaryAction.carryOn,
      );
    });

    test('listening stops at the ayah\'s end unless extended', () {
      expect(
        journeyAtAyahEnd(
          mode: JourneyMode.listen,
          targetReached: true,
          extended: false,
          alreadyShown: false,
        ),
        JourneyBoundaryAction.stopHere,
      );
      expect(
        journeyAtAyahEnd(
          mode: JourneyMode.listenAlong,
          targetReached: true,
          extended: true,
          alreadyShown: false,
        ),
        JourneyBoundaryAction.carryOn,
      );
      expect(
        journeyAtAyahEnd(
          mode: JourneyMode.listen,
          targetReached: false,
          extended: false,
          alreadyShown: false,
          oneAyah: true,
        ),
        JourneyBoundaryAction.stopHere,
      );
    });
  });

  group('analytics', () {
    final data = fixtureQuran();
    final now = DateTime(2026, 12, 24, 20);

    test('completed surahs and juz come from confirmed ayahs only', () {
      var j = newJourney(
        data: data,
        id: 'j',
        accountId: 'a',
        scope: JourneyScope.wholeQuran,
        minutes: 3,
        mode: JourneyMode.read,
        now: DateTime(2026, 12, 20),
      );
      j = commitJourneySession(
        data,
        j,
        JourneyCommit(
          sessionId: 's',
          mode: JourneyMode.read,
          source: JourneySessionSource.app,
          outcome: JourneySessionOutcome.finished,
          startedAt: now,
          endedAt: now,
          daySeconds: const {'2026-12-24': 240},
          confirmFrom: const QuranRef(1, 1),
          confirmTo: const QuranRef(2, 2),
        ),
      ).state;
      final a = journeyAnalytics(
        data: data,
        journey: j,
        pace: const JourneyPaceModel(),
        now: now,
      );
      expect(a.coveredAyahs, 5);
      expect(a.rangeAyahs, 9);
      expect(a.completedSurahs, [1]);
      expect(a.completedJuz, [1]);
      expect(a.completedDays, 1);
      expect(a.averageDailySeconds, 48); // 240 s over 5 days (20th-24th)
      expect(a.ayahsPerMinute, closeTo(1.25, 1e-9));
      expect(a.secondsLeftEstimate, greaterThan(0));
      expect(a.confidence, JourneyPaceConfidence.starting);
    });
  });

  group('controller', () {
    final data = fixtureQuran();
    late MemoryJourneyKeyValue kv;
    late Duration mono;
    late DateTime wall;

    ProviderContainer make() {
      final c = ProviderContainer(
        overrides: [
          quranDataProvider.overrideWith((ref) async => data),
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
      kv = MemoryJourneyKeyValue();
      mono = Duration.zero;
      wall = DateTime(2026, 12, 24, 7);
    });

    test('reading in the background does not count', () async {
      final c = make();
      final ctl = c.read(journeyControllerProvider.notifier);
      await ctl.load();
      await ctl.createJourney(
        scope: JourneyScope.wholeQuran,
        mode: JourneyMode.read,
      );
      await ctl.start();
      advance(20);
      ctl.reportActivity((a) => a.copyWith(appInFront: false));
      advance(300);
      ctl.reportActivity((a) => a.copyWith(appInFront: true));
      advance(10);
      await ctl.finish();
      final day = c.read(journeyControllerProvider).journey!.days.values.single;
      expect(day.readSeconds, 30);
    });

    test('listening counts only while the recitation plays', () async {
      final c = make();
      final ctl = c.read(journeyControllerProvider.notifier);
      await ctl.load();
      await ctl.createJourney(
        scope: JourneyScope.wholeQuran,
        mode: JourneyMode.listen,
      );
      await ctl.start();
      advance(10); // not playing yet
      ctl.reportActivity((a) => a.copyWith(audioPlaying: true));
      advance(45);
      ctl.reportActivity((a) => a.copyWith(audioPlaying: false));
      advance(20);
      await ctl.finish();
      final day = c.read(journeyControllerProvider).journey!.days.values.single;
      expect(day.listenSeconds, 45);
    });

    test('quiet reading asks; "no" drops the quiet time', () async {
      final c = make();
      final ctl = c.read(journeyControllerProvider.notifier);
      await ctl.load();
      await ctl.createJourney(
        scope: JourneyScope.wholeQuran,
        mode: JourneyMode.read,
      );
      await ctl.start();
      advance(400);
      ctl.tick();
      expect(c.read(journeyControllerProvider).askingStillReading, isTrue);
      ctl.answerStillReading(stillReading: false);
      expect(c.read(journeyControllerProvider).askingStillReading, isFalse);
      await ctl.finish();
      final secs = c
          .read(journeyControllerProvider)
          .journey!
          .days
          .values
          .single
          .readSeconds;
      expect(secs, journeyDefaultQuietSeconds);
    });

    test('a clean session teaches the pace; a skimmed one does not', () async {
      final c = make();
      final ctl = c.read(journeyControllerProvider.notifier);
      await ctl.load();
      await ctl.createJourney(
        scope: JourneyScope.wholeQuran,
        mode: JourneyMode.read,
      );
      await ctl.start();
      for (var i = 0; i < 6; i++) {
        advance(10);
        await ctl.next();
      }
      await ctl.finish(confirmCurrent: true);
      var pace = c.read(journeyControllerProvider).pace;
      expect(pace.entryOf(JourneyPaceKind.arabic).samples, 1);
      expect(await kv.read(quranJourneyPaceKey), isNotNull);

      // Skimming: many moves in a few seconds.
      await ctl.start();
      for (var i = 0; i < 2; i++) {
        mono += const Duration(milliseconds: 300);
        await ctl.next();
      }
      await ctl.finish(confirmCurrent: true);
      pace = c.read(journeyControllerProvider).pace;
      expect(pace.entryOf(JourneyPaceKind.arabic).samples, 1);
    });
  });
}
