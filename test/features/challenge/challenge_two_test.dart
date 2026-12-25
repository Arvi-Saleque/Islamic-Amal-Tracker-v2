// Amal Challenge 2 (the owner, 2026-12-24): brothers' and sisters' rules,
// 100 points a day, partial points capped at the target. Checked with the
// real join, the real repositories (in-memory database) and the real
// counting code, and against the server's numbers (migration 0092).
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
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
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/data/routine_amal_set.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/prayer_repository_test_factory.dart';
import '../../helpers/tracker_repository_test_factory.dart';

const _full = {
  'astaghfirullah': 500,
  'durood_shareef': 500,
  'three_quls': 6,
  'allahumma_ajirni': 14,
  'bismillahilladhi': 6,
  'hasbiyallahu': 14,
  'miswak': 5,
};

void main() {
  group('points (same numbers as the server, 0092)', () {
    final brother = amalChallenge2.partsOf(ChallengeGroup.brother);
    final sister = amalChallenge2.partsOf(ChallengeGroup.sister);

    test('each group has 100 points, the common part 60', () {
      int sum(List<ChallengePart> parts) =>
          parts.fold(0, (total, part) => total + part.points);
      expect(sum(brother), 100);
      expect(sum(sister), 100);
      expect(
        sum([
          for (final p in brother)
            if (_full.containsKey(p.key)) p,
        ]),
        60,
      );
    });

    test('a full day is 100 and complete; more than the target adds none', () {
      final day = {
        ..._full,
        'astaghfirullah': 700,
        'fard': 5,
        'jamaat': 5,
        'quran': 30,
      };
      expect(scoreChallengeDay(brother, day), (points: 100, complete: true));
    });

    test('partial points, rounded down (server: 28)', () {
      final score = scoreChallengeDay(brother, {
        'astaghfirullah': 250,
        'fard': 4,
        'jamaat': 1,
        'quran': 2,
        'unknown': 9,
      });
      expect(score, (points: 28, complete: false));
    });

    test('a sister: listening 10 minutes is the full Quran part', () {
      final score = scoreChallengeDay(sister, {
        ..._full,
        'waqt': 5,
        'quran_listen': 10,
      });
      expect(score, (points: 100, complete: true));
      // The better of the two: 1 of 5 read, 5 of 10 listened (server: 7).
      expect(
        scoreChallengeDay(sister, {'quran': 1, 'quran_listen': 5}).points,
        7,
      );
    });

    test('brothers count jamaat from 3, sisters have no jamaat part', () {
      expect(scoreChallengeDay(brother, {'jamaat': 3}).points, 15);
      expect(scoreChallengeDay(sister, {'jamaat': 5, 'fard': 5}).points, 0);
    });
  });

  group('join and counting', () {
    late AppDatabase database;
    late TrackerRepository tracker;
    late PrayerRepository prayers;
    late AmalChallengeService service;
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
      prayers = buildTestPrayerRepository(database: database);
      final settings = SettingsRepository(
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
      // The real rules and id, with today as day 1.
      challenge = AmalChallenge(
        id: amalChallenge2.id,
        start: today,
        days: amalChallenge2.days,
        dhikr: amalChallenge2.dhikr,
        groupParts: amalChallenge2.groupParts,
      );
    });

    tearDown(() => database.close());

    Future<List<TrackerItem>> allItems() async => [
      ...await tracker.getItems(TrackerSection.dhikr),
      ...await tracker.getItems(TrackerSection.dailyAmal),
      ...await tracker.getItems(TrackerSection.reading),
    ];

    Future<ChallengeDay> todayDay(ChallengeGroup group) async {
      final days = challengeTwoDays(
        challenge: challenge,
        group: group,
        today: today,
        dhikrLogs: await tracker.watchDhikrLogsBetween(today, today).first,
        prayerLogs: await prayers.watchPrayerLogsBetween(today, today).first,
        amalLogs: await tracker.watchDailyAmalLogsBetween(today, today).first,
        readingLogs: await tracker.watchReadingLogsBetween(today, today).first,
        items: await allItems(),
      );
      return days.single;
    }

    test('a brother: prayers, jamaat, miswak and Quran count', () async {
      await service.joinWithGroup(
        l10n,
        challenge,
        today,
        ChallengeGroup.brother,
      );
      final extras = challengeExtraItems(await allItems(), challenge);
      expect(
        extras.keys,
        containsAll([...challengeMiswakKeys.values, 'quran']),
      );
      for (final key in challengeWaqtDuaKeys.values) {
        expect(extras.containsKey(key), isFalse);
      }

      await prayers.ensurePrayerLogsForDate(today);
      final logs = await prayers.getPrayerLogsForDate(today);
      for (final log in logs) {
        await prayers.updateFardStatus(
          prayerLogId: log.id,
          fardStatus: FardStatus.prayed,
          punctualityStatus: PunctualityStatus.onTime,
          jamaatStatus: log.prayerName == 'isha'
              ? JamaatStatus.alone
              : JamaatStatus.congregation,
        );
      }
      for (final key in challengeMiswakKeys.values.take(3)) {
        await tracker.setDailyAmalCompletion(
          trackerItemId: extras[key]!.id,
          date: today,
          isCompleted: true,
        );
      }
      await tracker.setReadingProgress(
        trackerItemId: extras['quran']!.id,
        date: today,
        readingType: ReadingType.quran,
        completedValue: 5,
        unit: ReadingUnit.minutes,
      );

      final day = await todayDay(ChallengeGroup.brother);
      expect(day.countOf('fard'), 5);
      expect(day.countOf('jamaat'), 4);
      expect(day.countOf('miswak'), 3);
      expect(day.countOf('quran'), 5);
      // 15 + 15 + 10 + miswak 6 = 46.
      expect(day.points, 46);
      final params = challengeDayParams(challenge, day);
      expect((params['p_counts']! as Map).keys, isNot(contains('waqt')));
    });

    test('a sister: a time counts when she prayed or made dua, the server '
        'gets only the count', () async {
      await service.joinWithGroup(
        l10n,
        challenge,
        today,
        ChallengeGroup.sister,
      );
      final extras = challengeExtraItems(await allItems(), challenge);
      expect(
        extras.keys,
        containsAll(['quran_listen', ...challengeWaqtDuaKeys.values]),
      );

      await prayers.ensurePrayerLogsForDate(today);
      final fajr = (await prayers.getPrayerLogsForDate(
        today,
      )).singleWhere((log) => log.prayerName == 'fajr');
      await prayers.updateFardStatus(
        prayerLogId: fajr.id,
        fardStatus: FardStatus.prayed,
        punctualityStatus: PunctualityStatus.onTime,
        jamaatStatus: JamaatStatus.notApplicable,
      );
      // Fajr: prayed AND its dua still counts once.
      for (final slot in [
        RoutineSlot.afterFajr,
        RoutineSlot.afterDhuhr,
        RoutineSlot.afterAsr,
      ]) {
        await tracker.setDailyAmalCompletion(
          trackerItemId: extras[challengeWaqtDuaKeys[slot]]!.id,
          date: today,
          isCompleted: true,
        );
      }
      await tracker.setReadingProgress(
        trackerItemId: extras['quran_listen']!.id,
        date: today,
        readingType: ReadingType.quran,
        completedValue: 10,
        unit: ReadingUnit.minutes,
      );

      final day = await todayDay(ChallengeGroup.sister);
      expect(day.countOf('waqt'), 3);
      // waqt 3/5 of 25 = 15, Quran by listening 15.
      expect(day.points, 30);
      final counts = challengeDayParams(challenge, day)['p_counts']! as Map;
      expect(counts['waqt'], 3);
      // Listening 10 goes as Quran 5, never as listening (the owner,
      // 2026-12-25: the admin pages must not show who listened).
      expect(counts['quran'], 5);
      expect(counts.keys, isNot(contains('quran_listen')));
      expect(counts.keys, isNot(contains('fard')));
      for (final key in challengeWaqtDuaKeys.values) {
        expect(counts.keys, isNot(contains(key)));
      }
    });

    test('joining again makes no second copy', () async {
      for (var i = 0; i < 2; i++) {
        await service.joinWithGroup(
          l10n,
          challenge,
          today,
          ChallengeGroup.sister,
        );
      }
      final items = await allItems();
      final tagged = [
        for (final item in items)
          if (challengeTagOf(item, challenge) != null) item,
      ];
      final keys = [for (final item in tagged) challengeTagOf(item, challenge)];
      expect(keys.toSet().length, keys.length);
    });

    test(
      'the old dua dhikr card (4123, 4124) is put away for five amal',
      () async {
        final categoryId = (await tracker.getCategories(
          TrackerSection.dhikr,
        )).first.id;
        final oldId = await tracker.createTrackerItem(
          section: TrackerSection.dhikr,
          categoryId: categoryId,
          title: l10n.challengeWaqtDuaTitle,
          trackerType: TrackerType.counter,
          targetValue: 1,
          unit: 'count',
          iconKey: 'favorite',
          colorToken: 'dhikr',
          metadataJson: jsonEncode({
            challengeTagKey: challenge.id,
            challengeDhikrTagKey: challengeWaqtDuaKey,
          }),
        );
        await service.joinWithGroup(
          l10n,
          challenge,
          today,
          ChallengeGroup.sister,
        );
        final dhikr = await tracker.getItems(TrackerSection.dhikr);
        expect(
          dhikr.where((item) => item.id == oldId && !item.isArchived),
          isEmpty,
        );
        final extras = challengeExtraItems(await allItems(), challenge);
        expect(extras.containsKey(challengeWaqtDuaKey), isFalse);
        for (final key in challengeWaqtDuaKeys.values) {
          expect(extras[key]?.section, TrackerSection.dailyAmal.value);
        }
      },
    );

    test('the one-a-day miswak amal is put away for the five', () async {
      await RoutineAmalSetService(tracker).apply([
        RoutineAmalItem(
          key: 'use_miswak',
          section: TrackerSection.dailyAmal,
          title: l10n.presetUseMiswak,
          categoryName: 'Miswak',
          categoryCreateName: l10n.presetCategoryMiswak,
          iconKey: 'checklist',
          slots: challengeWaqtSlots,
        ),
      ]);
      await service.joinWithGroup(
        l10n,
        challenge,
        today,
        ChallengeGroup.brother,
      );
      final live = await tracker.getItems(TrackerSection.dailyAmal);
      expect(live.where((item) => item.title == l10n.presetUseMiswak), isEmpty);
      expect(
        challengeExtraItems(live, challenge).keys,
        containsAll(challengeMiswakKeys.values),
      );
    });
  });
}
