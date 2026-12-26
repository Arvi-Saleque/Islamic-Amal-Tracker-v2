// Challenge 2's join sheet (brother / sister) and its one sheet for the
// whole day, with the real repositories on an in-memory database.
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_provider.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_local_store.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_device_id_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_metadata_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_dao.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_outbox_writer.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/amal_challenge_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_cards.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_handle.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_leaderboard.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_server.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/domain/amal_challenge.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/presentation/amal_challenge_card.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/presentation/challenge_detail_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/presentation/challenge_tester_preview.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/presentation/challenge_two_sheet.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/providers/home_date_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_gender_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_time_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/excused_period.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_gender.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/data/routine_amal_set.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/dhikr/widgets/dhikr_dashboard.dart';

import '../../helpers/prayer_repository_test_factory.dart';
import '../../helpers/tracker_repository_test_factory.dart';

class _FakeServer extends ChallengeServer {
  _FakeServer(this.settings) : super(null, settings);

  final SettingsRepository settings;
  final joined = <(String, ChallengeGroup?)>[];

  @override
  Future<ChallengeHandleProblem?> claim(String handle) async {
    await settings.setSettingValue(
      challengeHandleSettingKey,
      normalizeChallengeHandle(handle),
    );
    return null;
  }

  @override
  Future<void> join(AmalChallenge challenge, {ChallengeGroup? group}) async =>
      joined.add((challenge.id, group));

  final boards = <String>[];

  @override
  Future<ChallengeLeaderboardSummary> leaderboardSummary(
    AmalChallenge challenge,
  ) async {
    boards.add(challenge.id);
    return const ChallengeLeaderboardSummary(
      people: 0,
      noMissPeople: 0,
      total: 0,
    );
  }
}

void main() {
  late AppDatabase database;
  late TrackerRepository tracker;
  late PrayerRepository prayers;
  late SettingsRepository settings;
  late AmalChallengeService service;
  late _FakeServer server;
  // Prayer rows are made only up to today, so the test runs on today.
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final l10n = lookupAppLocalizations(const Locale('bn'));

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
    server = _FakeServer(settings);
    await database.seedInitialData();
    // The day sheet's first-time intro is read (its own test clears it).
    await settings.setSettingValue(
      challengeIntroSettingKey(amalChallenge2),
      'seen',
    );
  });

  tearDown(() => database.close());

  Widget app(
    Widget home, {
    PrayerGender? gender,
    DailyPrayerTimes? times,
    bool liveView = false,
  }) => ProviderScope(
    overrides: [
      if (liveView) challengeLiveViewProvider.overrideWith(_LiveViewOn.new),
      if (times != null)
        prayerTimesProvider.overrideWith(
          (ref, date) async => PrayerTimesLoadResult(
            times: times,
            source: PrayerTimesSource.calculated,
          ),
        ),
      appDatabaseProvider.overrideWithValue(database),
      settingsRepositoryProvider.overrideWithValue(settings),
      trackerRepositoryProvider.overrideWithValue(tracker),
      prayerRepositoryProvider.overrideWithValue(prayers),
      challengeServerProvider.overrideWithValue(server),
      amalChallengeServiceProvider.overrideWithValue(service),
      todayDateProvider.overrideWithValue(today),
      prayerGenderProvider.overrideWith((ref) => Stream.value(gender)),
    ],
    child: MaterialApp(
      locale: const Locale('bn'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.fromPreset(AppThemePreset.iamLight),
      home: home,
    ),
  );

  Future<void> settle(WidgetTester tester, {int rounds = 20}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  test('the leaderboard asks for the challenge it shows', () async {
    // 4125 asked for challenge 1's board on challenge 2's page.
    final container = ProviderContainer(
      overrides: [challengeServerProvider.overrideWithValue(server)],
    );
    addTearDown(container.dispose);
    await container
        .read(challengeLeaderboardSourceProvider(amalChallenge2.id))
        .summary();
    await container
        .read(challengeLeaderboardSourceProvider(niyamahChallenge.id))
        .summary();
    expect(server.boards, [amalChallenge2.id, niyamahChallenge.id]);
  });

  testWidgets('join sheet: a sister picks her board and joins with it', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () =>
                    showChallengeJoinSheet(context, amalChallenge2),
                child: const Text('open'),
              ),
            ),
          ),
        ),
        gender: PrayerGender.female,
      ),
    );
    await tester.tap(find.text('open'));
    await settle(tester);
    // Step 2 of 4 (signing in was the first): brother or sister, preset
    // from the prayer page.
    expect(find.byKey(const ValueKey('challenge-two-join-step-0')), findsOne);
    expect(find.byKey(const ValueKey('challenge-two-group')), findsOneWidget);
    // The board is said once more before going on; going back stays here.
    await tester.tap(find.byKey(const ValueKey('challenge-two-join-next')));
    await settle(tester);
    expect(find.text(l10n.challenge2ConfirmGroupSister), findsOneWidget);
    await tester.tap(find.text(l10n.challenge2ConfirmGroupBack));
    await settle(tester);
    expect(find.byKey(const ValueKey('challenge-two-join-step-0')), findsOne);
    await tester.tap(find.byKey(const ValueKey('challenge-two-join-next')));
    await settle(tester);
    await tester.tap(
      find.byKey(const ValueKey('challenge-two-confirm-group-yes')),
    );
    await settle(tester);

    // Step 3: the name; an empty one does not go on.
    expect(find.byKey(const ValueKey('challenge-two-join-step-1')), findsOne);
    await tester.tap(find.byKey(const ValueKey('challenge-two-join-next')));
    await settle(tester);
    expect(find.byKey(const ValueKey('challenge-two-join-step-1')), findsOne);
    await tester.enterText(find.byType(TextField), 'sumaiya_1');
    await tester.tap(find.byKey(const ValueKey('challenge-two-join-next')));
    await settle(tester, rounds: 30);

    // Step 4: her own amal, each with "already there" or "will be added".
    expect(find.byKey(const ValueKey('challenge-two-join-step-2')), findsOne);
    expect(find.byKey(const ValueKey('challenge-two-rules-sister')), findsOne);
    expect(find.text(l10n.challenge2PartWaqt), findsOneWidget);
    expect(
      find.byKey(const ValueKey('challenge-two-join-fard-present')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('challenge-two-join-waqt-add')),
      findsOneWidget,
    );
    expect(server.joined, isEmpty);
    final join = find.byKey(const ValueKey('challenge-two-join-final'));
    await tester.ensureVisible(join);
    await tester.tap(join);
    await settle(tester, rounds: 60);
    expect(server.joined, [(amalChallenge2.id, ChallengeGroup.sister)]);
    final group = await tester.runAsync(
      () => settings.getSettingValue(challengeGroupSettingKey(amalChallenge2)),
    );
    expect(group, 'sister');
    await finish(tester);
  });

  Widget joinOpener() => Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => showChallengeJoinSheet(context, amalChallenge2),
          child: const Text('open'),
        ),
      ),
    ),
  );

  testWidgets('a set profile decides the board: only that one is offered', (
    tester,
  ) async {
    await tester.pumpWidget(app(joinOpener(), gender: PrayerGender.male));
    await tester.tap(find.text('open'));
    await settle(tester);
    expect(
      find.byKey(const ValueKey('challenge-two-group-brother')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('challenge-two-group-sister')),
      findsNothing,
    );
    expect(find.text(l10n.challenge2GroupFromProfileBrother), findsOneWidget);
    await finish(tester);
  });

  testWidgets('no profile: the pick is the board and goes to the profile', (
    tester,
  ) async {
    await tester.pumpWidget(app(joinOpener()));
    await tester.tap(find.text('open'));
    await settle(tester);
    expect(
      find.byKey(const ValueKey('challenge-two-group-brother')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('challenge-two-group-sister')));
    await settle(tester);
    expect(find.text(l10n.challenge2GroupSavedToProfile), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('challenge-two-join-next')));
    await settle(tester);
    await tester.tap(
      find.byKey(const ValueKey('challenge-two-confirm-group-yes')),
    );
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'maryam_1');
    await tester.tap(find.byKey(const ValueKey('challenge-two-join-next')));
    await settle(tester, rounds: 30);
    final join = find.byKey(const ValueKey('challenge-two-join-final'));
    await tester.ensureVisible(join);
    await tester.tap(join);
    await settle(tester, rounds: 60);
    expect(server.joined, [(amalChallenge2.id, ChallengeGroup.sister)]);
    expect(
      await tester.runAsync(
        () => settings.getSettingValue(prayerGenderSettingKey),
      ),
      'female',
    );
    await finish(tester);
  });

  testWidgets('the day sheet marks prayer and miswak through the app', (
    tester,
  ) async {
    final challenge = AmalChallenge(
      id: amalChallenge2.id,
      start: today,
      days: amalChallenge2.days,
      dhikr: amalChallenge2.dhikr,
      groupParts: amalChallenge2.groupParts,
    );
    await tester.runAsync(
      () =>
          service.joinWithGroup(l10n, challenge, today, ChallengeGroup.brother),
    );
    await tester.pumpWidget(
      app(Scaffold(body: ChallengeTwoSheet(challenge: challenge))),
    );
    await settle(tester, rounds: 30);
    expect(
      find.byKey(const ValueKey('challenge-two-waqt-after_fajr')),
      findsOne,
    );
    expect(find.text(l10n.challenge2PrayedJamaat), findsWidgets);

    await tester.tap(
      find.byKey(const ValueKey('challenge-two-after_fajr-jamaah')),
    );
    await settle(tester);
    await tester.tap(
      find.byKey(const ValueKey('challenge-two-after_fajr-miswak')),
    );
    await settle(tester);

    final fajr = (await tester.runAsync(
      () => prayers.getPrayerLogsForDate(today),
    ))!.singleWhere((log) => log.prayerName == 'fajr');
    expect(fajr.fardStatus, FardStatus.prayed.value);
    expect(fajr.jamaatStatus, JamaatStatus.congregation.value);
    final amal = await tester.runAsync(
      () => tracker.watchDailyAmalLogsForDate(today).first,
    );
    expect(amal!.where((log) => log.isCompleted), hasLength(1));
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  AmalChallenge startingToday() => AmalChallenge(
    id: amalChallenge2.id,
    start: today,
    days: amalChallenge2.days,
    dhikr: amalChallenge2.dhikr,
    groupParts: amalChallenge2.groupParts,
  );

  testWidgets('a tap in the day sheet can be taken back for 5 seconds', (
    tester,
  ) async {
    final challenge = startingToday();
    await tester.runAsync(
      () =>
          service.joinWithGroup(l10n, challenge, today, ChallengeGroup.brother),
    );
    await tester.pumpWidget(
      app(Scaffold(body: ChallengeTwoSheet(challenge: challenge))),
    );
    await settle(tester, rounds: 30);
    // The board and rules sit on top.
    expect(find.byKey(const ValueKey('challenge-two-leaderboard')), findsOne);
    expect(find.byKey(const ValueKey('challenge-two-rules')), findsOne);

    await tester.tap(
      find.byKey(const ValueKey('challenge-two-after_fajr-miswak')),
    );
    await settle(tester);
    expect(find.text(l10n.challenge2Undo), findsOne);
    var amal = await tester.runAsync(
      () => tracker.watchDailyAmalLogsForDate(today).first,
    );
    expect(amal!.where((log) => log.isCompleted), hasLength(1));

    await tester.tap(find.text(l10n.challenge2Undo));
    await settle(tester);
    amal = await tester.runAsync(
      () => tracker.watchDailyAmalLogsForDate(today).first,
    );
    expect(amal!.where((log) => log.isCompleted), isEmpty);

    // A prayer mark goes back to exactly what it was.
    await tester.tap(
      find.byKey(const ValueKey('challenge-two-after_fajr-jamaah')),
    );
    await settle(tester);
    await tester.tap(find.text(l10n.challenge2Undo));
    await settle(tester);
    final fajr = (await tester.runAsync(
      () => prayers.getPrayerLogsForDate(today),
    ))!.singleWhere((log) => log.prayerName == 'fajr');
    expect(fajr.fardStatus, isNot(FardStatus.prayed.value));
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  testWidgets('a done prayer time folds to one line, the same for sisters', (
    tester,
  ) async {
    final challenge = startingToday();
    await tester.runAsync(
      () =>
          service.joinWithGroup(l10n, challenge, today, ChallengeGroup.sister),
    );
    // Every prayer has started (00:00), so Isha runs now, Fajr is past.
    const midnight = TimeOfDay(hour: 0, minute: 0);
    await tester.pumpWidget(
      app(
        Scaffold(body: ChallengeTwoSheet(challenge: challenge)),
        times: DailyPrayerTimes(
          date: today,
          fajr: midnight,
          sunrise: midnight,
          dhuhr: midnight,
          asr: midnight,
          maghrib: midnight,
          isha: midnight,
          timezone: 'Asia/Dhaka',
          methodName: 'test',
        ),
      ),
    );
    await settle(tester, rounds: 30);
    expect(
      find.byKey(const ValueKey('challenge-two-after_fajr-now')),
      findsNothing,
    );
    await tester.tap(
      find.byKey(const ValueKey('challenge-two-after_fajr-dua')),
    );
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('challenge-two-dua-done')));
    await settle(tester);
    await tester.tap(
      find.byKey(const ValueKey('challenge-two-after_fajr-miswak')),
    );
    await settle(tester);
    // Done and not now: one line that does not say prayer or dua.
    expect(
      find.byKey(const ValueKey('challenge-two-after_fajr-folded')),
      findsOne,
    );
    expect(find.text(l10n.challenge2WaqtDoneLine(l10n.fajr)), findsOneWidget);
    expect(
      find.byKey(const ValueKey('challenge-two-after_fajr-dua')),
      findsNothing,
    );
    // Opened by hand, then folded again.
    await tester.tap(
      find.byKey(const ValueKey('challenge-two-after_fajr-folded')),
    );
    await settle(tester);
    expect(
      find.byKey(const ValueKey('challenge-two-after_fajr-dua')),
      findsOne,
    );
    await tester.tap(
      find.byKey(const ValueKey('challenge-two-after_fajr-fold')),
    );
    await settle(tester);
    expect(
      find.byKey(const ValueKey('challenge-two-after_fajr-folded')),
      findsOne,
    );
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  testWidgets('the counter adds +100 and moves on once a dhikr is full', (
    tester,
  ) async {
    final challenge = startingToday();
    await tester.runAsync(
      () =>
          service.joinWithGroup(l10n, challenge, today, ChallengeGroup.brother),
    );
    final items = await tester.runAsync(
      () => tracker.getItems(TrackerSection.dhikr),
    );
    final cards = challengeCards(items!, challenge);
    final istighfar = cards['astaghfirullah']!;
    final durood = cards['durood_shareef']!;
    await tester.pumpWidget(
      app(
        Scaffold(
          body: SingleChildScrollView(
            child: DhikrFocusCounter(
              date: today,
              itemIds: [istighfar.id, durood.id],
              initialId: istighfar.id,
              quickAmounts: const [10, 33, 100],
              advanceOnTarget: true,
              advanceDelay: Duration.zero,
              footer: (context, item, current, target) => Text(
                'over ${current - target}',
                key: const ValueKey('footer'),
              ),
            ),
          ),
        ),
      ),
    );
    await settle(tester, rounds: 30);
    expect(find.byKey(const ValueKey('dhikr-focus-minus')), findsOne);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byKey(const ValueKey('dhikr-focus-plus-100')));
      await settle(tester);
    }
    var logs = await tester.runAsync(
      () => tracker.watchDhikrLogsForDate(today).first,
    );
    expect(
      logs!
          .singleWhere((log) => log.trackerItemId == istighfar.id)
          .completedCount,
      500,
    );
    // Istighfar reached 500: the counter now shows Durood.
    expect(
      find.byKey(ValueKey('dhikr-focus-${durood.id}-day')),
      findsOneWidget,
    );
    // Back to Istighfar: it still counts past the goal.
    await tester.tap(find.byKey(const ValueKey('dhikr-focus-previous')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('dhikr-focus-plus-33')));
    await settle(tester);
    logs = await tester.runAsync(
      () => tracker.watchDhikrLogsForDate(today).first,
    );
    expect(
      logs!
          .singleWhere((log) => log.trackerItemId == istighfar.id)
          .completedCount,
      533,
    );
    expect(find.text('over 33'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  testWidgets('a sister: prayer OR dua at a time, not both', (tester) async {
    final challenge = AmalChallenge(
      id: amalChallenge2.id,
      start: today,
      days: amalChallenge2.days,
      dhikr: amalChallenge2.dhikr,
      groupParts: amalChallenge2.groupParts,
    );
    await tester.runAsync(
      () =>
          service.joinWithGroup(l10n, challenge, today, ChallengeGroup.sister),
    );
    await tester.pumpWidget(
      app(Scaffold(body: ChallengeTwoSheet(challenge: challenge))),
    );
    await settle(tester, rounds: 30);
    expect(find.text(l10n.challenge2WaqtOr), findsWidgets);

    // Dua at Fajr: a suggestion first, the tick on "করেছি"; then the
    // prayer buttons of Fajr can't be pressed.
    await tester.tap(
      find.byKey(const ValueKey('challenge-two-after_fajr-dua')),
    );
    await settle(tester);
    expect(find.text(l10n.challenge2DuaSuggestFajr), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('challenge-two-dua-done')));
    await settle(tester);
    expect(
      find.byKey(const ValueKey('challenge-two-after_fajr-one-only')),
      findsOne,
    );
    await tester.tap(
      find.byKey(const ValueKey('challenge-two-after_fajr-awal')),
    );
    await settle(tester);
    var fajr = (await tester.runAsync(
      () => prayers.getPrayerLogsForDate(today),
    ))!.singleWhere((log) => log.prayerName == 'fajr');
    expect(fajr.fardStatus, isNot(FardStatus.prayed.value));

    // Dua off again: now the prayer can be marked, and the dua can't.
    await tester.tap(
      find.byKey(const ValueKey('challenge-two-after_fajr-dua')),
    );
    await settle(tester);
    await tester.tap(
      find.byKey(const ValueKey('challenge-two-after_fajr-awal')),
    );
    await settle(tester);
    fajr = (await tester.runAsync(
      () => prayers.getPrayerLogsForDate(today),
    ))!.singleWhere((log) => log.prayerName == 'fajr');
    expect(fajr.fardStatus, FardStatus.prayed.value);
    await tester.tap(
      find.byKey(const ValueKey('challenge-two-after_fajr-dua')),
    );
    await settle(tester);
    final amal = await tester.runAsync(
      () => tracker.watchDailyAmalLogsForDate(today).first,
    );
    expect(amal!.where((log) => log.isCompleted), isEmpty);
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  testWidgets('with the switch on, a sister sees dua first; "not now" ticks '
      'nothing', (tester) async {
    final challenge = startingToday();
    await tester.runAsync(
      () =>
          service.joinWithGroup(l10n, challenge, today, ChallengeGroup.sister),
    );
    await tester.runAsync(
      () => settings.setSettingValue(
        prayerExcusedPeriodSettingKey,
        today.toIso8601String(),
      ),
    );
    await tester.pumpWidget(
      app(Scaffold(body: ChallengeTwoSheet(challenge: challenge))),
    );
    await settle(tester, rounds: 30);
    final dua = tester.getTopLeft(
      find.byKey(const ValueKey('challenge-two-after_fajr-dua')),
    );
    final prayer = tester.getTopLeft(
      find.byKey(const ValueKey('challenge-two-after_fajr-awal')),
    );
    expect(dua.dy, lessThan(prayer.dy));

    await tester.tap(
      find.byKey(const ValueKey('challenge-two-after_fajr-dua')),
    );
    await settle(tester);
    await tester.tap(find.text(l10n.challenge2DuaNotNow));
    await settle(tester);
    final amal = await tester.runAsync(
      () => tracker.watchDailyAmalLogsForDate(today).first,
    );
    expect(amal!.where((log) => log.isCompleted), isEmpty);
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  testWidgets('the intro shows once; the rules sheet shows the own group', (
    tester,
  ) async {
    final challenge = startingToday();
    await tester.runAsync(
      () => settings.clearSettingValue(challengeIntroSettingKey(challenge)),
    );
    await tester.runAsync(
      () =>
          service.joinWithGroup(l10n, challenge, today, ChallengeGroup.brother),
    );
    await tester.pumpWidget(
      app(Scaffold(body: ChallengeTwoSheet(challenge: challenge))),
    );
    await settle(tester, rounds: 30);
    expect(find.byKey(const ValueKey('challenge-two-intro')), findsOne);
    await tester.tap(find.byKey(const ValueKey('challenge-two-intro-ok')));
    await settle(tester);
    expect(find.byKey(const ValueKey('challenge-two-intro')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('challenge-two-rules')));
    await settle(tester);
    // Only the user's own group (the owner, 2026-12-25).
    expect(find.byKey(const ValueKey('challenge-two-rules-brother')), findsOne);
    expect(find.text(l10n.challenge2RulesBrotherJamaat), findsOneWidget);
    expect(
      find.byKey(const ValueKey('challenge-two-rules-sister')),
      findsNothing,
    );
    expect(find.text(l10n.challenge2RulesSisterWaqt), findsNothing);
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  testWidgets('the tester preview shows today as day 3 and saves nothing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(
      () => service.joinWithGroup(
        l10n,
        amalChallenge2,
        today,
        ChallengeGroup.brother,
      ),
    );
    await tester.pumpWidget(
      app(ChallengeTesterPreviewScreen(challenge: amalChallenge2)),
    );
    await settle(tester, rounds: 30);
    expect(find.byKey(const ValueKey('challenge-two-home-ring')), findsOne);
    expect(find.text('দিন ৩/৭'), findsOneWidget);
    expect(find.byKey(const ValueKey('challenge-two-points')), findsOne);
    final habits = find.byKey(
      const ValueKey('challenge-tester-preview-habits'),
    );
    expect(find.byKey(const ValueKey('challenge-board-preview')), findsOne);
    await tester.tap(habits);
    await settle(tester);
    expect(find.text(l10n.challenge2HabitsTitle), findsWidgets);
    final keep = find.text(l10n.challenge2HabitsKeepButton);
    await tester.ensureVisible(keep);
    await tester.tap(keep);
    await settle(tester);
    final answer = await tester.runAsync(
      () => settings.getSettingValue(challengeHabitsSettingKey(amalChallenge2)),
    );
    expect(answer, isNull);
    expect(tester.takeException(), isNull);
    await finish(tester);
  });

  testWidgets(
    'the tester\'s switch: the day sheet as on day 1',
    (tester) async {
      tester.view.physicalSize = const Size(800, 2600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(
        () => service.joinWithGroup(
          l10n,
          amalChallenge2,
          today,
          ChallengeGroup.brother,
        ),
      );
      final shown = challengeShiftedStart(amalChallenge2, today);
      await tester.pumpWidget(
        app(ChallengeTwoSheet(challenge: shown), liveView: true),
      );
      await settle(tester, rounds: 30);
      expect(find.byKey(const ValueKey('challenge-two-points')), findsOne);
      expect(find.text(l10n.challenge2BeforeStart), findsNothing);

      await tester.pumpWidget(
        app(ChallengeDetailScreen(challenge: shown), liveView: true),
      );
      await settle(tester, rounds: 10);
      await tester.tap(find.text(l10n.challengeTabLeaderboard));
      await settle(tester, rounds: 30);
      expect(find.text('abdullah_r'), findsWidgets);
      expect(server.boards, isEmpty);
      // Nothing of it is saved: the real days start on 27 Dec as before.
      expect(amalChallenge2.indexOf(today), isNull);
      await finish(tester);
    },
    skip: !today.isBefore(amalChallenge2.start),
  );

  testWidgets('challenge 1 results open from challenge 2 for its people', (
    tester,
  ) async {
    await tester.runAsync(
      () => settings.setSettingValue(
        challengeSettingKey(niyamahChallenge),
        '2026-12-07',
      ),
    );
    await tester.pumpWidget(
      app(ChallengeDetailScreen(challenge: amalChallenge2)),
    );
    await settle(tester);
    final button = find.byKey(const ValueKey('challenge-one-results'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await settle(tester);
    expect(find.text(l10n.challengeNiyamahWeek1), findsOneWidget);
    expect(find.byKey(const ValueKey('challenge-one-results')), findsNothing);
    await finish(tester);
  });

  testWidgets('no challenge 1 link for someone who did not join it', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(ChallengeDetailScreen(challenge: amalChallenge2)),
    );
    await settle(tester);
    expect(find.byKey(const ValueKey('challenge-one-results')), findsNothing);
    await finish(tester);
  });
}

class _LiveViewOn extends ChallengeLiveViewController {
  @override
  bool build() => true;
}
