import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/amal_challenge_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_handle.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_leaderboard.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_preview.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_server.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/domain/amal_challenge.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

Map<String, int> _fullDhikr() => {
  for (final dhikr in niyamahChallenge.dhikr) dhikr.key: dhikr.dayTarget,
};

ChallengeDhikr _dhikr(String key) =>
    niyamahChallenge.dhikr.firstWhere((d) => d.key == key);

void main() {
  group('niyamah challenge', () {
    test('runs 12-16 December (started again, 2026-12-11)', () {
      expect(niyamahChallenge.id, 'niyamah_2026_12');
      expect(niyamahChallenge.indexOf(DateTime(2026, 12, 11)), isNull);
      expect(niyamahChallenge.indexOf(DateTime(2026, 12, 12)), 0);
      expect(niyamahChallenge.indexOf(DateTime(2026, 12, 16, 23)), 4);
      expect(niyamahChallenge.indexOf(DateTime(2026, 12, 17)), isNull);
    });

    test('istighfar and durood 100 a day at any time', () {
      for (final key in ['astaghfirullah', 'durood_shareef']) {
        expect(_dhikr(key).anyTime, isTrue);
        expect(_dhikr(key).dayTarget, 100);
      }
    });

    test('morning and evening: three Quls 3, ajirni 7, bismillah 3, '
        'hasbiyallahu 7', () {
      const slots = [RoutineSlot.afterFajr, RoutineSlot.afterMaghrib];
      expect(_dhikr('three_quls').slots, slots);
      expect(_dhikr('three_quls').dayTarget, 6);
      expect(_dhikr('allahumma_ajirni').dayTarget, 14);
      expect(_dhikr('bismillahilladhi').dayTarget, 6);
      expect(_dhikr('hasbiyallahu').dayTarget, 14);
      expect(niyamahChallenge.dhikr, hasLength(6));
    });

    test('card shows from 4 days before until a week after', () {
      expect(currentAmalChallenge(DateTime(2026, 12, 7)), isNull);
      expect(currentAmalChallenge(DateTime(2026, 12, 8)), niyamahChallenge);
      expect(currentAmalChallenge(DateTime(2026, 12, 22)), niyamahChallenge);
      // Challenge 2 takes the card from 4 days before its start.
      expect(currentAmalChallenge(DateTime(2026, 12, 23)), amalChallenge2);
      expect(currentAmalChallenge(DateTime(2027, 1, 9)), amalChallenge2);
      expect(currentAmalChallenge(DateTime(2027, 1, 10)), isNull);
    });

    test('the reminder item "দরুদ" / "Durood" counts as durood', () {
      expect(challengeKeyOf('দরুদ'), 'durood_shareef');
      expect(challengeKeyOf('durood'), 'durood_shareef');
      expect(challengeKeyOf('astaghfirullah'), 'astaghfirullah');
    });
  });

  group('ChallengeDay', () {
    ChallengeDay day(Map<String, int> counts) => ChallengeDay(
      date: DateTime(2026, 12, 10),
      dhikrCounts: counts,
      challenge: niyamahChallenge,
    );

    test('complete with every dhikr, no prayers needed', () {
      final full = day(_fullDhikr());
      expect(full.complete, isTrue);
      expect(full.partsDone, full.totalParts);
      expect(full.totalParts, 6);
    });

    test('a dhikr short of its day target leaves the day open', () {
      final short = day({..._fullDhikr(), 'durood_shareef': 99});
      expect(short.complete, isFalse);
      expect(short.partsDone, short.totalParts - 1);
    });

    test('more than the target is fine and adds to the total', () {
      final more = day({..._fullDhikr(), 'astaghfirullah': 250});
      expect(more.complete, isTrue);
      expect(more.totalCount, 250 + 100 + 6 + 14 + 6 + 14);
    });
  });

  group('challengeSlotTargets (morning and evening dhikr)', () {
    final hasbiyallahu = _dhikr('hasbiyallahu');

    test('no times before: gets 7 after Fajr and after Maghrib', () {
      final (perTime, slots) = challengeSlotTargets(
        dhikr: hasbiyallahu,
        keysBefore: const [],
        metadataJson: null,
        targetValue: 7,
      );
      expect(perTime, 7);
      expect(slots, {'after_fajr': 7.0, 'after_maghrib': 7.0});
    });

    test('existing times keep higher counts', () {
      final (perTime, slots) = challengeSlotTargets(
        dhikr: hasbiyallahu,
        keysBefore: const ['after_fajr'],
        metadataJson: jsonEncode({
          'per_time_target': 3,
          'slot_targets': {'after_fajr': 10},
        }),
        targetValue: 10,
      );
      expect(perTime, 7);
      expect(slots['after_fajr'], 10);
      expect(slots['after_maghrib'], 7);
    });
  });

  group('with the database', () {
    late AppDatabase database;
    late TrackerRepository repository;

    setUp(() async {
      database = AppDatabase.forTesting(NativeDatabase.memory());
      repository = buildTestTrackerRepository(database: database);
      await database.seedInitialData();
    });

    tearDown(() async {
      await database.close();
    });

    Future<String> dhikrItem(String title, double target) async {
      final category = (await repository.getCategories(
        TrackerSection.dhikr,
      )).first;
      return repository.createTrackerItem(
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

    Future<TrackerItem> itemOf(String id) async => (await repository.getItems(
      TrackerSection.dhikr,
    )).firstWhere((item) => item.id == id);

    test('raiseDhikrDayTargetMinimum: 33 a day becomes 100', () async {
      final id = await dhikrItem('Astaghfirullah', 33);
      expect(await repository.raiseDhikrDayTargetMinimum(id, 100), isTrue);
      final item = await itemOf(id);
      expect(item.targetValue, 100);
      expect(jsonDecode(item.metadataJson!)['user_day_target'], 100);
    });

    test('raiseDhikrDayTargetMinimum: 300 a day stays', () async {
      final id = await dhikrItem('Astaghfirullah', 300);
      // The target stays; only the 100 is kept as the user's minimum, so
      // the reminders' plan never takes it below 100 (2026-12-11).
      await repository.raiseDhikrDayTargetMinimum(id, 100);
      expect((await itemOf(id)).targetValue, 300);
      expect(await repository.raiseDhikrDayTargetMinimum(id, 100), isFalse);
    });

    test('raiseDhikrDayTargetMinimum: 5 times of 40 (200) stay', () async {
      final id = await dhikrItem('Astaghfirullah', 40);
      await repository.setItemTimeKeys(
        trackerItemId: id,
        keys: [
          for (final slot in [
            RoutineSlot.afterFajr,
            RoutineSlot.afterDhuhr,
            RoutineSlot.afterAsr,
            RoutineSlot.afterMaghrib,
            RoutineSlot.afterIsha,
          ])
            RoutineTimeKey.builtin(slot),
        ],
      );
      await repository.setDhikrPerTime(id, 40);
      expect((await itemOf(id)).targetValue, 200);
      expect(await repository.raiseDhikrDayTargetMinimum(id, 100), isFalse);
      expect((await itemOf(id)).targetValue, 200);
    });

    test('raiseDhikrDayTargetMinimum: 2 times of 10 become 50 each, '
        'not 100 each', () async {
      final id = await dhikrItem('Durood Shareef', 10);
      await repository.setItemTimeKeys(
        trackerItemId: id,
        keys: [
          RoutineTimeKey.builtin(RoutineSlot.afterFajr),
          RoutineTimeKey.builtin(RoutineSlot.afterMaghrib),
        ],
      );
      await repository.setDhikrPerTime(id, 10);
      expect(await repository.raiseDhikrDayTargetMinimum(id, 100), isTrue);
      expect((await itemOf(id)).targetValue, 100);
    });

    test(
      'counts only the challenge own cards, not every card with the '
      'name (2026-12-11; challenge_counting_rules_test has the rules)',
      () async {
        final today = DateTime.now();
        final day = DateTime(today.year, today.month, today.day);
        final challenge = AmalChallenge(
          id: 'test',
          start: day,
          days: 7,
          dhikr: niyamahChallenge.dhikr,
        );
        final mine = await dhikrItem('Durood Shareef', 100);
        final other = await dhikrItem('দরুদ', 100);
        await repository.setItemMetadataValues(mine, {
          'challenge': 'test',
          'challenge_key': 'durood_shareef',
        });
        await repository.addDhikrCount(
          trackerItemId: mine,
          date: day,
          amount: 40,
        );
        await repository.addDhikrCount(
          trackerItemId: other,
          date: day,
          amount: 60,
        );
        final days = challengeDays(
          challenge: challenge,
          today: day,
          logs: await repository.watchDhikrLogsBetween(day, day).first,
          items: await repository.getItems(TrackerSection.dhikr),
        );
        expect(days, hasLength(1));
        expect(days.single.countOf('durood_shareef'), 40);
      },
    );
  });

  group('leaderboard name', () {
    test('empty asks for a name', () {
      expect(checkChallengeHandle(''), ChallengeHandleProblem.empty);
      expect(checkChallengeHandle('   '), ChallengeHandleProblem.empty);
    });

    test('3-20 letters, digits, _ . and spaces; Bangla too', () {
      expect(checkChallengeHandle('abdullah_99'), isNull);
      expect(checkChallengeHandle('আব্দুল্লাহ'), isNull);
      expect(checkChallengeHandle('Umm Maryam'), isNull);
      expect(checkChallengeHandle('ab'), ChallengeHandleProblem.invalid);
      expect(checkChallengeHandle('a' * 21), ChallengeHandleProblem.invalid);
      expect(
        checkChallengeHandle('me@mail.com'),
        ChallengeHandleProblem.invalid,
      );
    });

    test('stored trimmed with single spaces', () {
      expect(normalizeChallengeHandle('  Umm   Maryam '), 'Umm Maryam');
    });
  });

  group('server', () {
    test('a day goes up as its counts and whether it is complete', () {
      final day = ChallengeDay(
        date: DateTime(2026, 12, 8),
        dhikrCounts: {..._fullDhikr(), 'astaghfirullah': 130, 'other': 5},
        challenge: niyamahChallenge,
      );
      final params = challengeDayParams(niyamahChallenge, day);
      expect(params['p_challenge_id'], 'niyamah_2026_12');
      expect(params['p_day'], '2026-12-08');
      expect(params['p_complete'], isTrue);
      final counts = params['p_counts']! as Map<String, int>;
      expect(counts.keys, niyamahChallenge.dhikr.map((d) => d.key));
      expect(counts['astaghfirullah'], 130);
    });

    test('leaderboard rows from the server', () {
      final row = ChallengeLeaderboardRow.fromJson({
        'rank': 2,
        'handle': 'abdullah_99',
        'days_complete': 3,
        'total': 1240,
        'is_me': true,
      });
      expect(row.rank, 2);
      expect(row.handle, 'abdullah_99');
      expect(row.daysComplete, 3);
      expect(row.total, 1240);
      expect(row.isMe, isTrue);
      expect(row.place, 2);
      expect(row.dayFlags, isEmpty);
    });

    test('a page row has its place, day bars and the one-more-day rank', () {
      final row = ChallengeLeaderboardRow.fromJson({
        'place': 74,
        'rank': 73,
        'handle': 'আলিফ',
        'days_complete': 4,
        'total': 1503,
        'day_flags': '1101100',
        'is_me': true,
        'rank_with_one_more_day': 42,
      });
      expect(row.place, 74);
      expect(row.rank, 73);
      expect(row.dayFlags, [true, true, false, true, true, false, false]);
      expect(row.rankWithOneMoreDay, 42);
      final summary = ChallengeLeaderboardSummary.fromJson({
        'people': 128,
        'no_miss_people': 41,
        'total': 190000,
      });
      expect(summary.people, 128);
      expect(summary.noMissPeople, 41);
      expect(summary.total, 190000);
    });
  });

  group('leaderboard pages', () {
    ProviderContainer container0() {
      final container = ProviderContainer(
        overrides: [
          challengeLeaderboardSourceProvider(niyamahChallenge.id).overrideWith(
            (ref) => MemoryChallengeLeaderboardSource(
              challengePreviewBoard(myHandle: 'আলিফ'),
              pastDays: 5,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    Future<ChallengeLeaderboardState> settle(
      ProviderContainer container,
    ) async {
      for (var i = 0; i < 20; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      return container.read(
        challengeLeaderboardControllerProvider(niyamahChallenge.id),
      );
    }

    test('numbered pages of 20, and "show me" opens the own page', () async {
      final container = container0();
      final provider = challengeLeaderboardControllerProvider(
        niyamahChallenge.id,
      );
      container.listen(provider, (_, _) {});
      var state = await settle(container);
      expect(state.loading, isFalse);
      expect(state.summary!.people, 128);
      expect(state.summary!.noMissPeople, 41);
      expect(state.page, 1);
      expect(state.rows, hasLength(20));
      expect(state.rows.first.place, 1);
      expect(state.hasPrevious, isFalse);
      expect(state.hasNext, isTrue);
      expect(state.pageCount, 7);
      expect(state.me!.place, 73);
      expect(state.me!.rankWithOneMoreDay, 42);
      expect(state.myPage, 4);

      await container.read(provider.notifier).goToPage(2);
      state = container.read(provider);
      expect(state.rows.map((row) => row.place).first, 21);
      expect(state.firstPosition, 21);
      expect(state.hasPrevious, isTrue);

      await container.read(provider.notifier).goToPage(7);
      state = container.read(provider);
      expect(state.rows, hasLength(8));
      expect(state.rows.last.place, 128);
      expect(state.hasNext, isFalse);

      // Out of range: nothing changes.
      await container.read(provider.notifier).goToPage(8);
      expect(container.read(provider).page, 7);

      await container.read(provider.notifier).showMe();
      state = container.read(provider);
      expect(state.page, 4);
      expect(state.rows.any((row) => row.isMe), isTrue);
    });

    test('filter and search start again at page 1', () async {
      final container = container0();
      final provider = challengeLeaderboardControllerProvider(
        niyamahChallenge.id,
      );
      container.listen(provider, (_, _) {});
      await settle(container);
      await container.read(provider.notifier).goToPage(3);
      container.read(provider.notifier).setNoMiss(true);
      var state = await settle(container);
      expect(state.page, 1);
      expect(state.rows, hasLength(20));
      expect(state.pageCount, 3);
      await container.read(provider.notifier).goToPage(3);
      state = container.read(provider);
      expect(state.rows, hasLength(1));
      expect(state.hasNext, isFalse);

      container.read(provider.notifier).setNoMiss(false);
      container.read(provider.notifier).setSearch('ABDULLAH');
      state = await settle(container);
      expect(state.page, 1);
      expect(state.pageCount, isNull);
      expect(state.hasNext, isFalse);
      expect(state.rows.map((row) => row.handle), [
        'abdullah_99',
        'abdullah_99 2',
        'abdullah_99 3',
        'abdullah_99 4',
        'abdullah_99 5',
        'abdullah_99 6',
      ]);
      expect(state.rows.first.rank, 2);

      // "Show me" clears the search and opens the own page.
      await container.read(provider.notifier).showMe();
      state = container.read(provider);
      expect(state.search, isEmpty);
      expect(state.page, 4);
    });
  });
}
