// Amal Challenge 2's three extra features (the owner, 2026-12-25): today's
// remaining amal, everyone's totals, and keeping the amal after the
// challenge. Checked with the real join, repositories (in-memory database)
// and counting code.
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_bn.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/amal_challenge_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_cards.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_community.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/domain/amal_challenge.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/presentation/challenge_remaining_card.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/data/routine_amal_set.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

void main() {
  group('today\'s remaining amal', () {
    final brother = amalChallenge2.partsOf(ChallengeGroup.brother);
    final sister = amalChallenge2.partsOf(ChallengeGroup.sister);

    test('what is left of each part, in order; done parts are left out', () {
      final left = challengeLeftToday(brother, {
        'astaghfirullah': 425,
        'durood_shareef': 500,
        'three_quls': 6,
        'allahumma_ajirni': 14,
        'bismillahilladhi': 6,
        'hasbiyallahu': 14,
        'miswak': 5,
        'fard': 5,
        'jamaat': 3,
        'quran': 3,
      });
      expect(
        [for (final item in left) item.part.key],
        ['astaghfirullah', 'quran'],
      );
      expect([for (final item in left) item.left], [75, 2]);
    });

    test('a sister\'s Quran: minutes to read or minutes to listen', () {
      final left = challengeLeftToday(sister, {'quran': 1, 'quran_listen': 4});
      final quran = left.singleWhere((item) => item.part.key == 'quran');
      expect(quran.left, 4);
      expect(quran.altLeft, 6);
      // Listened 10: the part is done.
      expect(
        challengeLeftToday(sister, {
          'quran_listen': 10,
        }).any((item) => item.part.key == 'quran'),
        isFalse,
      );
    });

    test('a sister\'s Quran goes to the server as one count', () {
      final quran = amalChallenge2
          .partsOf(ChallengeGroup.sister)
          .singleWhere((part) => part.key == 'quran');
      expect(challengeCombinedCount(quran, const {'quran': 3}), 3);
      expect(challengeCombinedCount(quran, const {'quran_listen': 10}), 5);
      expect(challengeCombinedCount(quran, const {'quran_listen': 7}), 3);
      expect(
        challengeCombinedCount(quran, const {'quran': 2, 'quran_listen': 8}),
        4,
      );
    });

    testWidgets('the card shows the share, the count and the lines', (
      tester,
    ) async {
      final day = ChallengeDay(
        date: amalChallenge2.start,
        challenge: amalChallenge2,
        group: ChallengeGroup.brother,
        dhikrCounts: const {
          'astaghfirullah': 425,
          'durood_shareef': 400,
          'three_quls': 6,
          'allahumma_ajirni': 14,
          'bismillahilladhi': 6,
          'hasbiyallahu': 14,
          'miswak': 5,
          'fard': 5,
          'jamaat': 3,
          'quran': 3,
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('bn'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.fromPreset(AppThemePreset.iamLight),
          home: Scaffold(
            body: ChallengeRemainingCard(challenge: amalChallenge2, day: day),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // 100 - 2.25 - 3 - 4 = 90.75 -> 90.
      expect(find.text('আজকের আমল ৯০% সম্পন্ন'), findsOneWidget);
      expect(find.text('আর মাত্র ৩টি লক্ষ্য বাকি'), findsOneWidget);
      // The ring and the day of the challenge (its first day).
      expect(
        find.byKey(const ValueKey('challenge-two-home-ring')),
        findsOneWidget,
      );
      expect(find.text('দিন ১/৭'), findsOneWidget);
      expect(find.text('ইস্তিগফার — ৭৫ বার'), findsOneWidget);
      expect(find.text('দরুদ — ১০০ বার'), findsOneWidget);
      expect(find.text('কুরআন — ২ মিনিট'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('challenge-two-left-button')),
        findsOneWidget,
      );
    });
  });

  group('the end screen window', () {
    test('from the day after the last day until the card goes', () {
      final challenge = amalChallenge2;
      expect(challengeHabitsWindow(challenge, DateTime(2027, 1, 2)), isFalse);
      expect(challengeHabitsWindow(challenge, DateTime(2027, 1, 3)), isTrue);
      expect(challengeHabitsWindow(challenge, DateTime(2027, 1, 9)), isTrue);
      expect(challengeHabitsWindow(challenge, DateTime(2027, 1, 10)), isFalse);
      expect(
        challengeHabitsWindow(niyamahChallenge, DateTime(2026, 12, 18)),
        isFalse,
      );
    });

    test('a sister is also offered her dua and dhikr', () {
      expect(
        challengeHabitsFor(ChallengeGroup.sister),
        contains(ChallengeHabit.waqtDua),
      );
      expect(
        challengeHabitsFor(ChallengeGroup.brother),
        isNot(contains(ChallengeHabit.waqtDua)),
      );
    });
  });

  test('community totals read the function\'s one row', () {
    final totals = ChallengeCommunityTotals.fromResult([
      {
        'participants': 120,
        'durood': 250000,
        'istighfar': 300000,
        'quran_read_minutes': 900,
        'quran_listen_minutes': 400,
        'complete_days': 77,
      },
    ]);
    expect(totals.participants, 120);
    expect(totals.durood, 250000);
    expect(totals.istighfar, 300000);
    expect(totals.quranReadMinutes, 900);
    expect(totals.quranListenMinutes, 400);
    expect(totals.completeDays, 77);
    expect(ChallengeCommunityTotals.fromResult(null).participants, 0);
  });

  group('keeping the amal after the challenge', () {
    late AppDatabase database;
    late TrackerRepository tracker;
    late SettingsRepository settings;
    late AmalChallengeService service;
    late AmalChallenge challenge;
    late DateTime today;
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

    test('not kept: the challenge\'s own items go, the user\'s own get '
        'their old target back; kept ones stay', () async {
      // The user's own Istighfar, 100 a day, and one-a-day miswak.
      final categoryId = (await tracker.getCategories(
        TrackerSection.dhikr,
      )).first.id;
      final istighfarId = await tracker.createTrackerItem(
        section: TrackerSection.dhikr,
        categoryId: categoryId,
        title: l10n.presetAstaghfirullah,
        trackerType: TrackerType.counter,
        targetValue: 100,
        unit: 'count',
        iconKey: 'repeat',
        colorToken: 'dhikr',
      );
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
      final joined = await allItems();
      final istighfar = joined.singleWhere((item) => item.id == istighfarId);
      expect(istighfar.targetValue, 500);
      final made = challengeExtraItems(joined, challenge);
      final quranId = made[challengeQuranKey]!.id;
      final durood = challengeCards(
        await tracker.getItems(TrackerSection.dhikr),
        challenge,
      )['durood_shareef']!;
      expect(
        (jsonDecode(durood.metadataJson!) as Map)[challengeMadeKey],
        challenge.id,
      );

      await service.keepHabits(l10n, challenge, ChallengeGroup.brother, {
        ChallengeHabit.durood,
        ChallengeHabit.morningEvening,
      });

      final after = await allItems();
      // The user's own Istighfar: still there, 100 again, still counted
      // for the challenge's past days.
      final back = after.singleWhere((item) => item.id == istighfarId);
      expect(back.targetValue, 100);
      expect(challengeCardKey(back, challenge), 'astaghfirullah');
      expect(
        (jsonDecode(back.metadataJson!) as Map).containsKey(challengeBeforeKey),
        isFalse,
      );
      // Durood (kept, made by the challenge) stays.
      expect(after.any((item) => item.id == durood.id), isTrue);
      // Quran minutes and the five miswak (made by the challenge, not
      // kept) are put away; the one-a-day miswak is back.
      expect(after.any((item) => item.id == quranId), isFalse);
      final extrasAfter = challengeExtraItems(after, challenge);
      for (final key in challengeMiswakKeys.values) {
        expect(extrasAfter.containsKey(key), isFalse);
      }
      expect(
        after.where((item) => item.title == l10n.presetUseMiswak),
        hasLength(1),
      );
      expect(
        await settings.getSettingValue(challengeHabitsSettingKey(challenge)),
        challengeHabitsSaved,
      );
    });

    test('everything kept: nothing changes', () async {
      await service.joinWithGroup(
        l10n,
        challenge,
        today,
        ChallengeGroup.sister,
      );
      final before = {for (final item in await allItems()) item.id};
      await service.keepHabits(
        l10n,
        challenge,
        ChallengeGroup.sister,
        challengeHabitsFor(ChallengeGroup.sister).toSet(),
      );
      final after = {for (final item in await allItems()) item.id};
      expect(after, before);
    });

    test('the challenge\'s miswak, Quran and waqt dua items are locked '
        'while it runs, and free after it', () async {
      await service.joinWithGroup(
        l10n,
        challenge,
        today,
        ChallengeGroup.sister,
      );
      final extras = challengeExtraItems(await allItems(), challenge);
      expect(extras, isNotEmpty);
      expect(extras.containsKey(challengeQuranKey), isTrue);
      for (final key in challengeMiswakKeys.values) {
        expect(extras.containsKey(key), isTrue);
      }
      final before = amalChallenge2.start.subtract(const Duration(days: 2));
      final running = amalChallenge2.start.add(const Duration(days: 1));
      final after = amalChallenge2.lastDay.add(const Duration(days: 1));
      for (final item in extras.values) {
        for (final day in [before, running, amalChallenge2.lastDay]) {
          expect(isProtectedChallengeCard(item, day), isTrue);
          expect(isLockedChallengeCard(item, day), isTrue);
        }
        expect(isProtectedChallengeCard(item, after), isFalse);
        expect(isLockedChallengeCard(item, after), isFalse);
      }
      // The user's own items stay free.
      final ownId = await tracker.createTrackerItem(
        section: TrackerSection.dailyAmal,
        categoryId: extras.values.first.categoryId,
        title: 'নিজের আমল',
        trackerType: TrackerType.boolean,
        targetValue: 1,
        unit: 'times',
        iconKey: 'checklist',
        colorToken: 'amal',
      );
      final own = (await allItems()).singleWhere((item) => item.id == ownId);
      expect(isProtectedChallengeCard(own, running), isFalse);
      expect(isLockedChallengeCard(own, running), isFalse);
    });

    test('closing without an answer is "later", once', () async {
      await service.putHabitsOff(challenge);
      expect(
        await settings.getSettingValue(challengeHabitsSettingKey(challenge)),
        challengeHabitsLater,
      );
      await service.keepHabits(l10n, challenge, ChallengeGroup.brother, {});
      await service.putHabitsOff(challenge);
      expect(
        await settings.getSettingValue(challengeHabitsSettingKey(challenge)),
        challengeHabitsSaved,
      );
    });
  });
}
