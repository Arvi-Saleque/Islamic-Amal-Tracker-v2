import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/application/journey_controller.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/data/journey_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/domain/journey_engine.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran_journey/domain/journey_models.dart';

import '../quran/quran_fixture.dart';

/// Daily Quran Journey J1: the engine, its storage and the session
/// controller. The fixture Quran has 9 ayahs: Al-Fatiha 1-3, Al-Baqara
/// 1-4 (juz 2 from 2:3), Al-Imran 1-2.
void main() {
  final data = fixtureQuran();
  final t0 = DateTime(2026, 12, 24, 6);

  JourneyState journey({
    JourneyScope scope = JourneyScope.wholeQuran,
    int? number,
    int minutes = 5,
    JourneyMode mode = JourneyMode.read,
  }) => newJourney(
    data: data,
    id: 'j1',
    accountId: 'a',
    scope: scope,
    number: number,
    minutes: minutes,
    mode: mode,
    now: t0,
  );

  JourneyCommit session(
    String id, {
    Map<String, int> days = const {'2026-12-24': 60},
    QuranRef? from,
    QuranRef? to,
    JourneyMode? mode = JourneyMode.read,
    bool credited = true,
  }) => JourneyCommit(
    sessionId: id,
    mode: mode,
    source: JourneySessionSource.app,
    outcome: JourneySessionOutcome.finished,
    startedAt: t0,
    endedAt: t0.add(const Duration(minutes: 1)),
    daySeconds: days,
    confirmFrom: from,
    confirmTo: to,
    credited: credited,
  );

  group('ranges and boundaries', () {
    test('every scope', () {
      expect(
        journeyRangeFor(data, JourneyScope.wholeQuran),
        const QuranRange(QuranRef(1, 1), QuranRef(3, 2)),
      );
      expect(
        journeyRangeFor(data, JourneyScope.surah, number: 2),
        const QuranRange(QuranRef(2, 1), QuranRef(2, 4)),
      );
      expect(
        journeyRangeFor(data, JourneyScope.juz, number: 1),
        const QuranRange(QuranRef(1, 1), QuranRef(2, 2)),
      );
      expect(
        journeyRangeFor(data, JourneyScope.juz, number: 2),
        const QuranRange(QuranRef(2, 3), QuranRef(3, 2)),
      );
      expect(
        journeyRangeFor(
          data,
          JourneyScope.custom,
          custom: const QuranRange(QuranRef(2, 4), QuranRef(1, 2)),
        ),
        const QuranRange(QuranRef(1, 2), QuranRef(2, 4)),
      );
    });

    test('steps never pass the range or wrap round', () {
      final r = journeyRangeFor(data, JourneyScope.surah, number: 2);
      final end = journeyStep(data, r, const QuranRef(2, 4), 1);
      expect(end.moved, isFalse);
      expect(end.atRangeEnd, isTrue);
      expect(end.atSurahEnd, isTrue);
      final start = journeyStep(data, r, const QuranRef(2, 1), -1);
      expect(start.moved, isFalse);
      expect(start.atRangeStart, isTrue);
      final whole = journeyRangeFor(data, JourneyScope.wholeQuran);
      final cross = journeyStep(data, whole, const QuranRef(1, 3), 1);
      expect(cross.ref, const QuranRef(2, 1));
      expect(cross.newSurah, isTrue);
      expect(journeyStep(data, whole, const QuranRef(2, 2), 1).newJuz, isTrue);
      expect(
        journeyStep(data, whole, const QuranRef(3, 2), 1).atQuranEnd,
        isTrue,
      );
    });
  });

  group('commit', () {
    test('confirmed ayahs move the position; time goes to the day', () {
      final r = commitJourneySession(
        data,
        journey(),
        session('s1', from: const QuranRef(1, 1), to: const QuranRef(1, 2)),
      );
      expect(r.newlyConfirmed, 2);
      expect(r.state.position, const QuranRef(1, 3));
      expect(r.state.lastConfirmed, const QuranRef(1, 2));
      final day = r.state.days['2026-12-24']!;
      expect(day.readSeconds, 60);
      expect(day.ayahsConfirmed, 2);
      expect(day.sessions, 1);
    });

    test('the same session counted twice counts once', () {
      final once = commitJourneySession(
        data,
        journey(),
        session('s1', from: const QuranRef(1, 1), to: const QuranRef(1, 1)),
      ).state;
      final twice = commitJourneySession(
        data,
        once,
        session('s1', from: const QuranRef(1, 1), to: const QuranRef(1, 1)),
      );
      expect(twice.alreadyCounted, isTrue);
      expect(twice.state.days['2026-12-24']!.readSeconds, 60);
      expect(twice.state.history, hasLength(1));
    });

    test('micro sessions add up: 60+40+80+60+60 s reach 5 minutes', () {
      var s = journey();
      final parts = [60, 40, 80, 60, 60];
      for (var i = 0; i < parts.length; i++) {
        s = commitJourneySession(
          data,
          s,
          session('m$i', days: {'2026-12-24': parts[i]}),
        ).state;
        final done = s.days['2026-12-24']!.completed;
        expect(done, i == parts.length - 1, reason: 'after part $i');
      }
      expect(s.days['2026-12-24']!.activeSeconds, 300);
      expect(s.days['2026-12-24']!.sessions, 5);
    });

    test(
      'reading an earlier part again adds no coverage and keeps the place',
      () {
        var s = commitJourneySession(
          data,
          journey(),
          session('a', from: const QuranRef(1, 1), to: const QuranRef(2, 1)),
        ).state;
        expect(s.position, const QuranRef(2, 2));
        final r = commitJourneySession(
          data,
          s,
          session('b', from: const QuranRef(1, 2), to: const QuranRef(1, 3)),
        );
        s = r.state;
        expect(r.newlyConfirmed, 0);
        expect(s.position, const QuranRef(2, 2));
        expect(journeyCoveredInRange(data, s), 4);
      },
    );

    test('the last ayah completes the journey; nothing starts over', () {
      final s = commitJourneySession(
        data,
        journey(scope: JourneyScope.surah, number: 3),
        session('x', from: const QuranRef(3, 1), to: const QuranRef(3, 2)),
      );
      expect(s.completedNow, isTrue);
      expect(s.state.isCompleted, isTrue);
      expect(s.state.position, const QuranRef(3, 2));
      expect(s.state.completedAt, isNotNull);
    });

    test('an abandoned session is kept but not counted', () {
      final s = commitJourneySession(
        data,
        journey(),
        session(
          'z',
          from: const QuranRef(1, 1),
          to: const QuranRef(1, 3),
          credited: false,
        ),
      ).state;
      expect(s.days, isEmpty);
      expect(s.position, const QuranRef(1, 1));
      expect(s.history.single.credited, isFalse);
    });

    test('read, listen and listen-along time are kept apart', () {
      var s = journey();
      s = commitJourneySession(
        data,
        s,
        session('r', mode: JourneyMode.read),
      ).state;
      s = commitJourneySession(
        data,
        s,
        session('l', mode: JourneyMode.listen),
      ).state;
      s = commitJourneySession(
        data,
        s,
        session('a', mode: JourneyMode.listenAlong),
      ).state;
      final d = s.days['2026-12-24']!;
      expect([d.readSeconds, d.listenSeconds, d.alongSeconds], [60, 60, 60]);
      expect(s.secondsOf(JourneyMode.listen), 60);
      expect(s.totalSeconds, 180);
    });
  });

  group('days', () {
    test('time over midnight is split between the two days', () {
      final split = journeySplitByDay(DateTime(2026, 12, 25, 0, 0, 10), 30);
      expect(split, {'2026-12-25': 10, '2026-12-24': 20});
    });

    test('no debt: today asks only today\'s target', () {
      final s = journey(minutes: 3);
      expect(journeySecondsLeftToday(s, DateTime(2026, 12, 30, 9)), 180);
      expect(journeyMissedDays(s, DateTime(2026, 12, 27)), [
        '2026-12-24',
        '2026-12-25',
        '2026-12-26',
      ]);
    });

    test('paused days are neither missed nor owed', () {
      var s = journey();
      s = setJourneyPaused(s, true, DateTime(2026, 12, 25, 8));
      s = setJourneyPaused(s, false, DateTime(2026, 12, 27, 8));
      expect(journeyDayPaused(s, '2026-12-25'), isTrue);
      expect(journeyDayPaused(s, '2026-12-27'), isFalse);
      expect(journeyMissedDays(s, DateTime(2026, 12, 28)), [
        '2026-12-24',
        '2026-12-27',
      ]);
    });

    test('a partial day is missed but not skipped', () {
      final s = commitJourneySession(
        data,
        journey(),
        session('p', days: {'2026-12-24': 30}),
      ).state;
      final today = DateTime(2026, 12, 26);
      expect(journeyMissedDays(s, today), ['2026-12-24', '2026-12-25']);
      expect(journeySkippedDays(s, today), ['2026-12-25']);
    });
  });

  group('printed mushaf', () {
    final now = DateTime(2026, 12, 24, 21);

    test('time only, without a range', () {
      final r = commitJourneySession(
        data,
        journey(),
        journeyMushafEntry(id: 'm', date: now, minutes: 10, now: now),
      );
      expect(r.state.days['2026-12-24']!.mushafSeconds, 600);
      expect(r.state.position, const QuranRef(1, 1));
      expect(r.state.coverage.count, 0);
    });

    test('a range counts only when confirmed', () {
      const range = QuranRange(QuranRef(1, 1), QuranRef(1, 3));
      final unconfirmed = commitJourneySession(
        data,
        journey(),
        journeyMushafEntry(
          id: 'a',
          date: now,
          minutes: 5,
          range: range,
          now: now,
        ),
      );
      expect(unconfirmed.state.coverage.count, 0);
      final confirmed = commitJourneySession(
        data,
        journey(),
        journeyMushafEntry(
          id: 'b',
          date: now,
          minutes: 5,
          range: range,
          confirmRange: true,
          now: now,
        ),
      );
      expect(confirmed.newlyConfirmed, 3);
      expect(confirmed.state.position, const QuranRef(2, 1));
    });

    test('a range elsewhere counts but does not move the place', () {
      final r = commitJourneySession(
        data,
        journey(),
        journeyMushafEntry(
          id: 'c',
          date: now,
          minutes: 5,
          range: const QuranRange(QuranRef(2, 2), QuranRef(2, 3)),
          confirmRange: true,
          now: now,
        ),
      );
      expect(r.newlyConfirmed, 2);
      expect(r.state.position, const QuranRef(1, 1));
    });

    test('an earlier day goes to that day', () {
      final r = commitJourneySession(
        data,
        journey(),
        journeyMushafEntry(
          id: 'd',
          date: DateTime(2026, 12, 22),
          minutes: 4,
          now: now,
        ),
      );
      expect(r.state.days['2026-12-22']!.mushafSeconds, 240);
    });
  });

  group('storage', () {
    test('round trip and newer data left alone', () async {
      final s = commitJourneySession(
        data,
        journey(),
        session('s', from: const QuranRef(1, 1), to: const QuranRef(1, 2)),
      ).state;
      final back = JourneyState.fromJson(
        jsonDecode(s.encode()),
        ayahCount: data.ayahCount,
      )!;
      expect(back.position, s.position);
      expect(back.coverage.has(1), isTrue);
      expect(back.coverage.has(2), isFalse);
      expect(back.days['2026-12-24']!.readSeconds, 60);
      expect(back.committedIds, ['s']);

      final kv = MemoryJourneyKeyValue();
      final store = JourneyStore(kv, accountId: () async => 'a');
      kv.values[quranJourneyKey] = jsonEncode({
        'a': {'v': 99},
      });
      final loaded = await store.load(ayahCount: data.ayahCount);
      expect(loaded.isNewer, isTrue);
      expect(await store.save(s), isFalse);
    });

    test('each account sees only its own journey and session', () async {
      final kv = MemoryJourneyKeyValue();
      var account = 'a';
      final store = JourneyStore(kv, accountId: () async => account);
      await store.save(journey());
      await store.saveLive(
        JourneyLiveSession(
          id: 'live',
          ownerId: 'a',
          journeyId: 'j1',
          mode: JourneyMode.read,
          source: JourneySessionSource.app,
          startedAt: t0,
          startPosition: const QuranRef(1, 1),
          position: const QuranRef(1, 1),
        ),
      );
      account = 'b';
      expect((await store.load(ayahCount: 9)).state, isNull);
      expect(await store.loadLive(), isNull);
      await store.clearLive();
      account = 'a';
      expect((await store.load(ayahCount: 9)).state, isNotNull);
      expect((await store.loadLive())!.id, 'live');
    });
  });

  group('session controller', () {
    late MemoryJourneyKeyValue kv;
    late String account;
    late DateTime wall;
    late Duration mono;

    ProviderContainer make() {
      final c = ProviderContainer(
        overrides: [
          quranDataProvider.overrideWith((ref) async => data),
          journeyKeyValueProvider.overrideWithValue(kv),
          journeyStoreProvider.overrideWith(
            (ref) => JourneyStore(kv, accountId: () async => account),
          ),
          journeyClockProvider.overrideWithValue(() => wall),
          journeyMonotonicProvider.overrideWithValue(() => mono),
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
      account = 'a';
      wall = t0;
      mono = Duration.zero;
    });

    test('reading: next confirms, finish counts time and moves on', () async {
      final c = make();
      final ctl = c.read(journeyControllerProvider.notifier);
      await ctl.load();
      await ctl.createJourney(
        scope: JourneyScope.wholeQuran,
        minutes: 3,
        mode: JourneyMode.read,
      );
      expect(await ctl.start(), isTrue);
      advance(50);
      final step = await ctl.next();
      expect(step!.ref, const QuranRef(1, 2));
      advance(30);
      final r = await ctl.finish();
      expect(r!.newlyConfirmed, 1);
      final j = c.read(journeyControllerProvider).journey!;
      expect(j.position, const QuranRef(1, 2));
      expect(j.days['2026-12-24']!.readSeconds, 80);
      expect(c.read(journeyControllerProvider).live, isNull);
    });

    test('no second session at once', () async {
      final c = make();
      final ctl = c.read(journeyControllerProvider.notifier);
      await ctl.load();
      await ctl.createJourney(scope: JourneyScope.wholeQuran);
      expect(await ctl.start(), isTrue);
      expect(await ctl.start(), isFalse);
    });

    test('pause stops the count; a clock change does not add time', () async {
      final c = make();
      final ctl = c.read(journeyControllerProvider.notifier);
      await ctl.load();
      await ctl.createJourney(
        scope: JourneyScope.wholeQuran,
        mode: JourneyMode.read,
      );
      await ctl.start();
      advance(20);
      await ctl.pause();
      advance(100);
      await ctl.resume();
      wall = wall.add(const Duration(hours: 2)); // phone clock moved
      mono += const Duration(seconds: 10);
      await ctl.finish();
      final day = c.read(journeyControllerProvider).journey!.days.values.single;
      expect(day.activeSeconds, 30);
    });

    test('a killed app: the session comes back and is counted once', () async {
      var c = make();
      var ctl = c.read(journeyControllerProvider.notifier);
      await ctl.load();
      await ctl.createJourney(
        scope: JourneyScope.wholeQuran,
        mode: JourneyMode.read,
      );
      await ctl.start();
      advance(40);
      await ctl.next();
      await ctl.checkpoint();
      advance(10); // lost: after the last checkpoint
      c.dispose();

      c = make();
      ctl = c.read(journeyControllerProvider.notifier);
      await ctl.load();
      final view = c.read(journeyControllerProvider);
      expect(view.interrupted, isNotNull);
      expect(await ctl.start(), isFalse, reason: 'one session at a time');
      await ctl.recoverInterrupted();
      var j = c.read(journeyControllerProvider).journey!;
      expect(j.days.values.single.readSeconds, 40);
      expect(j.position, const QuranRef(1, 2));
      expect(await kv.read(quranJourneyLiveKey), isNull);

      // A second load finds nothing more to count.
      c.dispose();
      c = make();
      ctl = c.read(journeyControllerProvider.notifier);
      await ctl.load();
      j = c.read(journeyControllerProvider).journey!;
      expect(c.read(journeyControllerProvider).interrupted, isNull);
      expect(j.days.values.single.readSeconds, 40);
    });

    test('an old interrupted session is counted by itself', () async {
      var c = make();
      var ctl = c.read(journeyControllerProvider.notifier);
      await ctl.load();
      await ctl.createJourney(
        scope: JourneyScope.wholeQuran,
        mode: JourneyMode.read,
      );
      await ctl.start();
      advance(30);
      await ctl.checkpoint();
      c.dispose();
      wall = wall.add(const Duration(hours: 9));
      c = make();
      ctl = c.read(journeyControllerProvider.notifier);
      await ctl.load();
      final view = c.read(journeyControllerProvider);
      expect(view.interrupted, isNull);
      expect(view.journey!.days.values.single.activeSeconds, 30);
    });

    test(
      'another account on the phone sees nothing; the first gets it back',
      () async {
        var c = make();
        var ctl = c.read(journeyControllerProvider.notifier);
        await ctl.load();
        await ctl.createJourney(scope: JourneyScope.wholeQuran);
        await ctl.start();
        advance(25);
        await ctl.checkpoint();
        c.dispose();

        account = 'b';
        c = make();
        ctl = c.read(journeyControllerProvider.notifier);
        await ctl.load();
        expect(c.read(journeyControllerProvider).journey, isNull);
        expect(c.read(journeyControllerProvider).interrupted, isNull);
        c.dispose();

        account = 'a';
        c = make();
        ctl = c.read(journeyControllerProvider.notifier);
        await ctl.load();
        expect(c.read(journeyControllerProvider).interrupted, isNotNull);
      },
    );

    test('one ayah: confirms that ayah, real time, goal not faked', () async {
      final c = make();
      final ctl = c.read(journeyControllerProvider.notifier);
      await ctl.load();
      await ctl.createJourney(
        scope: JourneyScope.wholeQuran,
        minutes: 3,
        mode: JourneyMode.read,
      );
      await ctl.start(oneAyah: true);
      advance(25);
      final r = await ctl.finish();
      expect(r!.newlyConfirmed, 1);
      final day = c.read(journeyControllerProvider).journey!.days.values.single;
      expect(day.activeSeconds, 25);
      expect(day.completed, isFalse);
    });

    test('abandon counts nothing; continue tomorrow keeps the ayah', () async {
      final c = make();
      final ctl = c.read(journeyControllerProvider.notifier);
      await ctl.load();
      await ctl.createJourney(
        scope: JourneyScope.wholeQuran,
        mode: JourneyMode.read,
      );
      await ctl.start();
      advance(30);
      await ctl.abandon();
      var j = c.read(journeyControllerProvider).journey!;
      expect(j.days, isEmpty);
      await ctl.start();
      advance(30);
      await ctl.finish(); // without confirming the ayah on screen
      j = c.read(journeyControllerProvider).journey!;
      expect(j.position, const QuranRef(1, 1));
      expect(j.days.values.single.activeSeconds, 30);
    });

    test('target reached, extend, then finish', () async {
      final c = make();
      final ctl = c.read(journeyControllerProvider.notifier);
      await ctl.load();
      await ctl.createJourney(
        scope: JourneyScope.wholeQuran,
        minutes: 1,
        mode: JourneyMode.read,
      );
      await ctl.start();
      advance(59);
      expect(ctl.targetReached(), isFalse);
      advance(2);
      expect(ctl.targetReached(), isTrue);
      await ctl.extend();
      expect(c.read(journeyControllerProvider).live!.extended, isTrue);
      ctl.touch();
      advance(30);
      await ctl.finish();
      expect(
        c
            .read(journeyControllerProvider)
            .journey!
            .days
            .values
            .single
            .activeSeconds,
        91,
      );
    });

    test('a finished journey does not start again', () async {
      final c = make();
      final ctl = c.read(journeyControllerProvider.notifier);
      await ctl.load();
      await ctl.createJourney(
        scope: JourneyScope.surah,
        number: 3,
        mode: JourneyMode.read,
      );
      await ctl.start();
      await ctl.next();
      final r = await ctl.finish(confirmCurrent: true);
      expect(r!.completedNow, isTrue);
      expect(await ctl.start(), isFalse);
      expect(c.read(journeyControllerProvider).message, 'journey complete');
    });

    test('the daily target changes today, not earlier days', () async {
      final c = make();
      final ctl = c.read(journeyControllerProvider.notifier);
      await ctl.load();
      await ctl.createJourney(scope: JourneyScope.wholeQuran, minutes: 3);
      await ctl.addMushafSession(minutes: 2, date: DateTime(2026, 12, 23));
      await ctl.addMushafSession(minutes: 1);
      await ctl.updateSettings(minutes: 10);
      final j = c.read(journeyControllerProvider).journey!;
      expect(j.days['2026-12-23']!.goalSeconds, 180);
      expect(j.days['2026-12-24']!.goalSeconds, 600);
      expect(j.config.dailySeconds, 600);
    });
  });
}
