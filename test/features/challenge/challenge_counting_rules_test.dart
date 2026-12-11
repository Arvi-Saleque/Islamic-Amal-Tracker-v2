// The owner's counting rules for the amal challenge (2026-12-11), checked
// with the real join, the real repository (in-memory database) and the real
// counting code.
//
// Rule 1: only the six dhikr count, and only the challenge's own cards
//         (tagged on join; not any card with the same name).
// Rule 2: the four morning/evening dhikr count at most 20 + 20 = 40 a day:
//         3/7 at Fajr and 3/7 at Maghrib, whatever is done to the cards.
// Rule 3: Istighfar and Durood: 100 completes the day, no upper limit
//         (10,000 a day against typing mistakes); taps, typed numbers and
//         the reminders' "Recited" all count, on the same card.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_bn.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/amal_challenge_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_cards.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_server.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/domain/amal_challenge.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/dhikr_interval_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/dhikr_interval_settings.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/data/routine_amal_set.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

const _fajr = RoutineSlot.afterFajr;
const _maghrib = RoutineSlot.afterMaghrib;
const _timed = [
  'three_quls',
  'allahumma_ajirni',
  'bismillahilladhi',
  'hasbiyallahu',
];

void main() {
  late AppDatabase database;
  late TrackerRepository tracker;
  late AmalChallengeService service;
  late SettingsRepository settings;
  late DateTime today;
  late AmalChallenge challenge;
  final l10n = AppLocalizationsBn();

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    final deviceIdService = SyncDeviceIdService(
      SyncMetadataDao(database),
      localStore: MemorySyncDeviceIdLocalStore(),
    );
    final outboxWriter = SyncOutboxWriter(SyncOutboxDao(database));
    tracker = buildTestTrackerRepository(
      database: database,
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
    );
    settings = SettingsRepository(
      database: database,
      outboxWriter: outboxWriter,
      deviceIdService: deviceIdService,
    );
    service = AmalChallengeService(
      tracker: tracker,
      amalSet: RoutineAmalSetService(tracker),
      settings: settings,
    );
    await database.seedInitialData();
    final now = DateTime.now();
    today = DateTime(now.year, now.month, now.day);
    // The real rules and id, with today as day 1 (counts are written today).
    challenge = AmalChallenge(
      id: niyamahChallenge.id,
      start: today,
      days: niyamahChallenge.days,
      dhikr: niyamahChallenge.dhikr,
    );
  });

  tearDown(() => database.close());

  ChallengeDhikr rule(String key) =>
      challenge.dhikr.firstWhere((d) => d.key == key);

  Future<String> card(String title, {double target = 100}) async {
    final category = (await tracker.getCategories(TrackerSection.dhikr)).first;
    return tracker.createTrackerItem(
      section: TrackerSection.dhikr,
      categoryId: category.id,
      title: title,
      trackerType: TrackerType.counter,
      targetValue: target,
      unit: 'count',
      iconKey: 'repeat',
      colorToken: 'dhikr',
    );
  }

  Future<List<TrackerItem>> items() => tracker.getItems(TrackerSection.dhikr);

  Future<Map<String, TrackerItem>> join() async {
    await service.join(l10n, challenge, today);
    return challengeCards(await items(), challenge);
  }

  Future<void> tap(String id, int amount, {RoutineSlot? slot}) =>
      tracker.addDhikrCount(
        trackerItemId: id,
        date: today,
        amount: amount,
        routineSlot: slot == null ? null : RoutineTimeKey.builtin(slot),
      );

  Future<void> reminder(String id, int amount) => tracker.addDhikrCount(
    trackerItemId: id,
    date: today,
    amount: amount,
    fromReminder: true,
  );

  Future<ChallengeDay> day() async => challengeDays(
    challenge: challenge,
    today: today,
    logs: await tracker.watchDhikrLogsBetween(today, today).first,
    items: await items(),
  ).single;

  int timedTotal(ChallengeDay d) =>
      _timed.fold(0, (sum, key) => sum + d.countOf(key));

  group('join tags exactly one card per dhikr', () {
    test('six cards, each tagged with its key', () async {
      final cards = await join();
      expect(cards.keys.toSet(), {
        'astaghfirullah',
        'durood_shareef',
        ..._timed,
      });
      final tagged = (await items()).where(
        (item) => challengeCardKey(item, challenge) != null,
      );
      expect(tagged, hasLength(6));
    });

    test('a user\'s two "তিন কুল" cards before joining: only one is the '
        'challenge\'s', () async {
      await card('তিন কুল', target: 3);
      await card('তিন কুল', target: 3);
      await join();
      final tagged = (await items()).where(
        (item) => challengeCardKey(item, challenge) == 'three_quls',
      );
      expect(tagged, hasLength(1));
    });

    test('joined on an old build (no tags): the app tags the same cards '
        'when it starts', () async {
      final first = await join();
      for (final item in first.values) {
        await tracker.setItemMetadataValues(item.id, {
          challengeTagKey: null,
          challengeDhikrTagKey: null,
          dhikrNoCapKey: null,
        });
      }
      expect(challengeCards(await items(), challenge), isEmpty);
      await service.tagCards(l10n, challenge);
      final again = challengeCards(await items(), challenge);
      expect(
        {for (final e in again.entries) e.key: e.value.id},
        {for (final e in first.entries) e.key: e.value.id},
      );
    });

    test('tagging again changes nothing', () async {
      final first = await join();
      await service.tagCards(l10n, challenge);
      final again = challengeCards(await items(), challenge);
      for (final key in first.keys) {
        expect(again[key]!.id, first[key]!.id);
        expect(again[key]!.version, first[key]!.version, reason: key);
      }
    });
  });

  group('Rule 1: only the six dhikr, only the challenge\'s cards', () {
    test('other dhikr and the user\'s own cards are not counted and not '
        'sent', () async {
      final cards = await join();
      await tap(cards['astaghfirullah']!.id, 50);
      for (final title in [
        'Subhanallah',
        'Sayyidul Istighfar',
        'আমার নিজের জিকির',
        'আস্তাগফিরুল্লাহ', // a second, own Istighfar card
        'দরুদ শরিফ', // a second, own Durood card
        'দুরুদ',
      ]) {
        await tap(await card(title), 100);
      }
      final d = await day();
      expect(d.dhikrCounts, {'astaghfirullah': 50});
      expect(d.totalCount, 50);
      final sent =
          challengeDayParams(challenge, d)['p_counts']! as Map<String, int>;
      expect(sent.keys.toSet(), challenge.dhikr.map((x) => x.key).toSet());
      expect(sent.values.fold<int>(0, (a, b) => a + b), 50);
    });

    test('a renamed challenge card still counts', () async {
      final cards = await join();
      await tracker.renameTrackerItem(cards['durood_shareef']!.id, 'দুরুদ');
      await tap(cards['durood_shareef']!.id, 120);
      expect((await day()).countOf('durood_shareef'), 120);
    });
  });

  group('Rule 2: morning/evening at most 20 + 20', () {
    test('the rule: 20 a time, 40 a day', () {
      expect(_timed.fold(0, (s, k) => s + rule(k).perTime), 20);
      expect(_timed.fold(0, (s, k) => s + rule(k).dayTarget), 40);
    });

    test('extra taps stop at 3/7 a time: 40 a day', () async {
      final cards = await join();
      for (final key in _timed) {
        final id = cards[key]!.id;
        await tap(id, 50, slot: _fajr);
        await tap(id, 50, slot: _maghrib);
      }
      final d = await day();
      for (final key in _timed) {
        expect(d.countOf(key), rule(key).dayTarget, reason: key);
      }
      expect(timedTotal(d), 40);
    });

    test(
      'a second "তিন কুল" card made later adds nothing (18 on 12-10)',
      () async {
        final cards = await join();
        final own = await card('তিন কুল', target: 100);
        await tap(cards['three_quls']!.id, 3, slot: _fajr);
        await tap(cards['three_quls']!.id, 3, slot: _maghrib);
        await tap(own, 12);
        expect((await day()).countOf('three_quls'), 6);
      },
    );

    test('the card\'s count raised to 10 a time still counts 3 + 3', () async {
      final cards = await join();
      final id = cards['three_quls']!.id;
      await tracker.setDhikrPerTime(id, 10);
      await tap(id, 10, slot: _fajr);
      await tap(id, 10, slot: _maghrib);
      expect((await day()).countOf('three_quls'), 6);
    });

    test('6 at Fajr alone is 3, not a full day', () async {
      final cards = await join();
      final id = cards['three_quls']!.id;
      await tracker.setDhikrPerTime(id, 6);
      await tap(id, 6, slot: _fajr);
      final d = await day();
      expect(d.countOf('three_quls'), 3);
      expect(d.dhikrDone(rule('three_quls')), isFalse);
    });

    test('a third time (after Isha) adds nothing', () async {
      final cards = await join();
      final id = cards['hasbiyallahu']!.id;
      await tracker.setItemTimeKeys(
        trackerItemId: id,
        keys: [
          RoutineTimeKey.builtin(_fajr),
          RoutineTimeKey.builtin(_maghrib),
          RoutineTimeKey.builtin(RoutineSlot.afterIsha),
        ],
      );
      await tap(id, 7, slot: _fajr);
      await tap(id, 7, slot: _maghrib);
      await tap(id, 7, slot: RoutineSlot.afterIsha);
      expect((await day()).countOf('hasbiyallahu'), 14);
    });

    test('a card with 10 a time before joining becomes 3 a time', () async {
      final own = await card('তিন কুল', target: 20);
      await tracker.setItemTimeKeys(
        trackerItemId: own,
        keys: [RoutineTimeKey.builtin(_fajr), RoutineTimeKey.builtin(_maghrib)],
      );
      await tracker.setDhikrPerTime(own, 10);
      final cards = await join();
      expect(cards['three_quls']!.id, own);
      expect(cards['three_quls']!.targetValue, 6);
    });

    test('"করেছিলাম" fills a time up to 3/7 and counts', () async {
      final cards = await join();
      final id = cards['allahumma_ajirni']!.id;
      await tracker.markDhikrTimesDone(
        trackerItemId: id,
        date: today,
        targets: {
          RoutineTimeKey.builtin(_fajr): 7,
          RoutineTimeKey.builtin(_maghrib): 7,
        },
      );
      expect((await day()).countOf('allahumma_ajirni'), 14);
    });

    test(
      'the morning/evening cards are locked, Istighfar/Durood are not',
      () async {
        final cards = await join();
        final running = DateTime(2026, 12, 13);
        final real = challengeCards(await items(), niyamahChallenge);
        // Tagged with the real challenge's id, so the real dates apply.
        expect(real.keys, cards.keys);
        for (final key in _timed) {
          expect(isLockedChallengeCard(real[key]!, running), isTrue);
          expect(
            isLockedChallengeCard(real[key]!, DateTime(2026, 12, 17)),
            isFalse,
          );
        }
        expect(
          isLockedChallengeCard(real['astaghfirullah']!, running),
          isFalse,
        );
        for (final item in real.values) {
          expect(isCurrentChallengeCard(item, running), isTrue);
        }
      },
    );
  });

  group('Rule 3: Istighfar and Durood, 100 or more', () {
    test('taps go past 100', () async {
      final cards = await join();
      await tap(cards['astaghfirullah']!.id, 350);
      await tap(cards['durood_shareef']!.id, 250);
      final d = await day();
      expect(d.countOf('astaghfirullah'), 350);
      expect(d.countOf('durood_shareef'), 250);
    });

    test('a typed number goes past 100', () async {
      final cards = await join();
      await tracker.setDhikrCount(
        trackerItemId: cards['astaghfirullah']!.id,
        date: today,
        completedCount: 500,
        targetCount: 100,
      );
      expect((await day()).countOf('astaghfirullah'), 500);
    });

    test('taps and the reminder add up on the same card', () async {
      final cards = await join();
      final id = cards['astaghfirullah']!.id;
      await tap(id, 100);
      await reminder(id, 300);
      expect((await day()).countOf('astaghfirullah'), 400);
    });

    test('the reminder counts into the challenge\'s card, also with a '
        'reminder-made "দরুদ" card and an older own card', () async {
      await card('দরুদ শরীফ', target: 33); // the user's own, oldest
      final cards = await join();
      await card('দরুদ'); // made by a reminder later
      final all = await items();
      expect(
        dhikrIntervalItemsOf(DhikrIntervalKind.durood, all).first.id,
        cards['durood_shareef']!.id,
      );
      expect(
        dhikrIntervalItemsOf(DhikrIntervalKind.istighfar, all).first.id,
        cards['astaghfirullah']!.id,
      );
    });

    test('100 completes the day; at most 10,000 a day counts', () async {
      final cards = await join();
      await tap(cards['astaghfirullah']!.id, 100);
      await tap(cards['durood_shareef']!.id, 25000);
      final d = await day();
      expect(d.dhikrDone(rule('astaghfirullah')), isTrue);
      expect(d.countOf('durood_shareef'), 10000);
    });

    test('only Istighfar and Durood have no cap', () async {
      final cards = await join();
      for (final entry in cards.entries) {
        expect(
          dhikrHasNoCap(entry.value),
          rule(entry.key).anyTime,
          reason: entry.key,
        );
      }
    });
  });

  group('a full day', () {
    test('all six done: complete, 40 + Istighfar + Durood', () async {
      final cards = await join();
      for (final key in _timed) {
        await tap(cards[key]!.id, 7, slot: _fajr);
        await tap(cards[key]!.id, 7, slot: _maghrib);
      }
      await tap(cards['astaghfirullah']!.id, 300);
      await reminder(cards['durood_shareef']!.id, 150);
      final d = await day();
      expect(d.complete, isTrue);
      expect(d.totalCount, 40 + 300 + 150);
      expect(challengeDayParams(challenge, d)['p_complete'], isTrue);
    });
  });

  group('the restart on 12 Dec', () {
    test('5 days, 12-16 Dec; the server\'s day bars start 2 days earlier', () {
      expect(niyamahChallenge.start, DateTime(2026, 12, 12));
      expect(niyamahChallenge.days, 5);
      expect(niyamahChallenge.lastDay, DateTime(2026, 12, 16));
      expect(niyamahChallenge.boardDaysBefore, 2);
      final row = ChallengeLeaderboardRow.fromJson({
        'rank': 1,
        'handle': 'x',
        'days_complete': 2,
        'total': 300,
        'day_flags': '0011000',
        'is_me': false,
      }, skipDays: niyamahChallenge.boardDaysBefore);
      expect(row.dayFlags, [true, true, false, false, false]);
    });
  });

  group('the 6 cards can\'t be lost while the challenge runs', () {
    test('all 6 are protected from removal until 16 Dec', () async {
      final ownId = await card('সুবহানাল্লাহ');
      await join();
      final real = challengeCards(await items(), niyamahChallenge);
      expect(real.length, 6);
      for (final item in real.values) {
        expect(isProtectedChallengeCard(item, DateTime(2026, 12, 11)), isTrue);
        expect(isProtectedChallengeCard(item, DateTime(2026, 12, 16)), isTrue);
        expect(isProtectedChallengeCard(item, DateTime(2026, 12, 17)), isFalse);
      }
      final own = (await items()).firstWhere((item) => item.id == ownId);
      expect(isProtectedChallengeCard(own, DateTime(2026, 12, 13)), isFalse);
    });

    test(
      'a removed card comes back on the next start, with its counts',
      () async {
        final cards = await join();
        await tap(cards['three_quls']!.id, 3, slot: _fajr);
        await tap(cards['astaghfirullah']!.id, 150);
        // Removed with an earlier build (or another phone).
        await tracker.archiveTrackerItem(cards['three_quls']!.id);
        await tracker.archiveTrackerItem(cards['astaghfirullah']!.id);
        expect((await day()).countOf('three_quls'), 0);
        expect((await day()).countOf('astaghfirullah'), 0);

        final tagged = await service.tagCards(l10n, challenge, today: today);
        expect(tagged.length, 6);
        final live = challengeCards(await items(), challenge);
        expect(live.length, 6);
        expect(live['three_quls']!.id, isNot(cards['three_quls']!.id));
        expect(live['astaghfirullah']!.id, isNot(cards['astaghfirullah']!.id));
        final d = await day();
        expect(d.countOf('three_quls'), 3);
        expect(d.countOf('astaghfirullah'), 150);
        // Still 3 at Fajr + 3 at Maghrib, and no cap on Istighfar.
        await tap(live['three_quls']!.id, 6, slot: _maghrib);
        expect((await day()).countOf('three_quls'), 6);
        expect(
          RoutineTimeKey.listFromValue(live['three_quls']!.routineSlot),
          containsAll([
            RoutineTimeKey.builtin(_fajr),
            RoutineTimeKey.builtin(_maghrib),
          ]),
        );
        expect(dhikrHasNoCap(live['astaghfirullah']!), isTrue);

        // Running it again moves nothing twice.
        await service.tagCards(l10n, challenge, today: today);
        expect((await day()).countOf('astaghfirullah'), 150);
        expect(challengeCards(await items(), challenge).length, 6);
      },
    );

    test('after the challenge ends a removed card stays removed', () async {
      final cards = await join();
      await tracker.archiveTrackerItem(cards['hasbiyallahu']!.id);
      await service.tagCards(
        l10n,
        challenge,
        today: challenge.lastDay.add(const Duration(days: 1)),
      );
      final live = challengeCards(await items(), challenge);
      expect(live.containsKey('hasbiyallahu'), isFalse);
      expect(live.length, 5);
    });
  });

  group('the Durood/Istighfar reminders and the challenge cards', () {
    test(
      'the reminders\' plan is the target at once, never below 100',
      () async {
        final cards = await join();
        final id = cards['astaghfirullah']!.id;
        Future<double?> target() async =>
            (await items()).firstWhere((item) => item.id == id).targetValue;
        expect(await target(), 100);
        // Installed at 5 PM: 8 reminders × 11 = 88 left today.
        await tracker.applyDhikrReminderTarget(id, 88);
        expect(await target(), 100);
        // Installed in the morning: 20 reminders × 11 = 220.
        await tracker.applyDhikrReminderTarget(id, 220);
        expect(await target(), 220);
        // Reminders turned off: back to 100.
        await tracker.applyDhikrReminderTarget(id, 0);
        expect(await target(), 100);
      },
    );

    test('the reminders\' target goes to the challenge card, even when the '
        'settings point at an own card', () async {
      final own = await card('ইস্তিগফার', target: 33);
      final cards = await join();
      final reminders = DhikrIntervalService(
        settingsRepository: settings,
        trackerRepository: tracker,
        loadL10n: () async => l10n,
        isAndroid: false,
      );
      final found = await reminders.findTrackerItem(
        DhikrIntervalKind.istighfar,
        own,
      );
      expect(found?.id, cards['astaghfirullah']!.id);
    });
  });
}
