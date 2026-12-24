// The tester account (the owner's own email): its board change and reset,
// with the real repositories on an in-memory database.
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
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_handle.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_server.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/domain/amal_challenge.dart';
import 'package:islamic_amal_tracker_v2/core/auth/domain/auth_user.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_tester.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/presentation/challenge_tester_sheet.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/providers/home_date_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_gender_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_gender.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/data/routine_amal_set.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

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

  final resets = <String>[];

  @override
  Future<void> join(AmalChallenge challenge, {ChallengeGroup? group}) async =>
      joined.add((challenge.id, group));

  @override
  Future<void> resetMine(AmalChallenge challenge) async =>
      resets.add(challenge.id);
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
  });

  tearDown(() => database.close());

  Widget app(Widget home, {PrayerGender? gender}) => ProviderScope(
    overrides: [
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

  test('only the owner\'s email is the tester', () {
    AuthUser user(String email) => AuthUser(id: 'u', email: email);
    expect(isChallengeTester(user('alifsalek.as@gmail.com')), isTrue);
    expect(isChallengeTester(user(' AlifSalek.as@Gmail.com ')), isTrue);
    expect(isChallengeTester(user('someone@gmail.com')), isFalse);
    expect(isChallengeTester(user('alifsalek.as@gmail.com.evil.com')), isFalse);
    expect(isChallengeTester(null), isFalse);
  });

  test('change board, then reset: the join and the board are gone', () async {
    await service.joinWithGroup(
      l10n,
      amalChallenge2,
      today,
      ChallengeGroup.brother,
    );
    await service.changeGroup(l10n, amalChallenge2, ChallengeGroup.sister);
    expect(
      await settings.getSettingValue(challengeGroupSettingKey(amalChallenge2)),
      'sister',
    );
    final items = [
      ...await tracker.getItems(TrackerSection.dailyAmal),
      ...await tracker.getItems(TrackerSection.reading),
    ];
    final tagged = challengeExtraItems(items, amalChallenge2);
    expect(tagged.keys, containsAll(challengeWaqtDuaKeys.values));
    expect(tagged.keys, contains(challengeQuranListenKey));

    await service.resetJoin(amalChallenge2);
    expect(
      await settings.getSettingValue(challengeGroupSettingKey(amalChallenge2)),
      isNull,
    );
    expect(
      await settings.getSettingValue(challengeSettingKey(amalChallenge2)),
      isNull,
    );
  });

  testWidgets('tester sheet: board change goes to the server first; reset', (
    tester,
  ) async {
    await tester.runAsync(
      () => service.joinWithGroup(
        l10n,
        amalChallenge2,
        today,
        ChallengeGroup.brother,
      ),
    );
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () =>
                    showChallengeTesterSheet(context, amalChallenge2),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await settle(tester);
    expect(find.byKey(const ValueKey('challenge-tester-group')), findsOne);

    await tester.tap(find.text(l10n.challenge2Sister));
    await settle(tester, rounds: 40);
    expect(server.joined, [(amalChallenge2.id, ChallengeGroup.sister)]);
    expect(
      await tester.runAsync(
        () =>
            settings.getSettingValue(challengeGroupSettingKey(amalChallenge2)),
      ),
      'sister',
    );

    await tester.tap(find.byKey(const ValueKey('challenge-tester-reset')));
    await settle(tester);
    await tester.tap(
      find.byKey(const ValueKey('challenge-tester-reset-confirm')),
    );
    await settle(tester, rounds: 40);
    expect(server.resets, [amalChallenge2.id]);
    expect(
      await tester.runAsync(
        () => settings.getSettingValue(challengeSettingKey(amalChallenge2)),
      ),
      isNull,
    );
    expect(find.byKey(const ValueKey('challenge-tester-group')), findsNothing);
    await finish(tester);
  });
}
