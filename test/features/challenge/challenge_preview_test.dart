import 'package:drift/native.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';
import 'package:islamic_amal_tracker_v2/core/auth/domain/auth_user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database_seed.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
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
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_preview.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/domain/amal_challenge.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/presentation/amal_challenge_card.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/data/routine_amal_set.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

class _SignedIn extends AuthNotifier {
  @override
  AuthState build() => const AuthAuthenticated(
    AuthUser(id: 'user-1', email: 'user@example.com', displayName: 'Test'),
    restoreStatus: AuthRestoreStatus.normalPullComplete,
  );
}

/// The video build (`--dart-define=CHALLENGE_PREVIEW=true`): join, name
/// check, made-up days and leaderboard, a real join on the phone (no
/// challenge server). Run with
/// `flutter test --dart-define=CHALLENGE_PREVIEW=true test/features/challenge/challenge_preview_test.dart`.
void main() {
  late AppDatabase database;
  late TrackerRepository tracker;
  late SettingsRepository settings;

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
    await database.seedInitialData();
  });

  tearDown(() async {
    await database.close();
  });

  testWidgets(
    'join adds the dhikr, then days and the leaderboard with my name',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authNotifierProvider.overrideWith(_SignedIn.new),
            settingsRepositoryProvider.overrideWithValue(settings),
            challengeTodayProvider.overrideWithValue(niyamahChallenge.dayAt(5)),
            amalChallengeServiceProvider.overrideWithValue(
              AmalChallengeService(
                tracker: tracker,
                amalSet: RoutineAmalSetService(tracker),
                settings: settings,
              ),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('bn'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.fromPreset(AppThemePreset.iamLight),
            home: const Scaffold(
              body: SingleChildScrollView(child: AmalChallengeCard()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'যোগ দিন'));
      await tester.runAsync(() => Future<void>.delayed(Durations.long2));
      await tester.pumpAndSettle();

      final join = find.widgetWithText(FilledButton, 'যোগ দিন').last;
      await tester.enterText(find.byType(TextField), 'sumaiya');
      await tester.ensureVisible(join);
      await tester.tap(join);
      await tester.pumpAndSettle();
      expect(find.textContaining('আগে থেকেই কেউ নিয়েছে'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Saleque');
      await tester.ensureVisible(join);
      await tester.tap(join);
      await tester.pumpAndSettle();
      expect(find.text('লিডারবোর্ডে আপনার নাম'), findsNothing);
      expect(find.text('চ্যালেঞ্জে যোগ দিয়েছেন · Saleque'), findsOneWidget);
      expect(find.text('৭ দিনের ৪ দিন পূর্ণ'), findsOneWidget);
      expect(find.textContaining('আজ বাকি'), findsOneWidget);

      await tester.tap(find.text('৭ দিনের হিসাব দেখুন'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('লিডারবোর্ড'));
      await tester.pumpAndSettle();
      expect(find.text('আপনি · Saleque'), findsOneWidget);
      expect(find.text('#৭৩'), findsOneWidget);
      expect(
        find.text('৪/৭ দিন · ১,৫০৩ জিকির · আজ পূর্ণ করলে ~#৪২'),
        findsOneWidget,
      );

      // A real join on the phone: the name, the join and the dhikr items.
      final saved = await tester.runAsync(
        () async => [
          await settings.getSettingValue(challengeHandleSettingKey),
          await settings.getSettingValue(challengeSettingKey(niyamahChallenge)),
          (await tracker.getItems(TrackerSection.dhikr)).length,
        ],
      );
      expect(saved![0], 'Saleque');
      expect(saved[1], isNotNull);
      expect(saved[2], niyamahChallenge.dhikr.length);
      // Miswak after the five prayers, one item.
      final all = await tester.runAsync(
        () => tracker.getItems(TrackerSection.dailyAmal),
      );
      final miswak = [
        for (final item in all!)
          if (item.title ==
              lookupAppLocalizations(const Locale('bn')).presetUseMiswak)
            item.routineSlot,
      ];
      expect(miswak, hasLength(1));
      expect(
        miswak.single!.split(','),
        containsAll([
          'after_fajr',
          'after_dhuhr',
          'after_asr',
          'after_maghrib',
          'after_isha',
        ]),
      );
      // Drop the tree so Drift's stream timers run before the test ends.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    },
    skip: !kChallengePreview,
  );

  testWidgets('joined before the start: the card still opens the details '
      '(2026-12-08)', (tester) async {
    final before = niyamahChallenge.start.subtract(const Duration(days: 2));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(_SignedIn.new),
          challengeTodayProvider.overrideWithValue(before),
          challengeJoinedProvider(
            niyamahChallenge.id,
          ).overrideWith((ref) => Stream.value('2026-12-08')),
          challengeDaysProvider(
            niyamahChallenge.id,
          ).overrideWithValue(const AsyncValue.data(<ChallengeDay>[])),
          challengeHandleProvider.overrideWith((ref) => Stream.value('alif')),
        ],
        child: MaterialApp(
          locale: const Locale('bn'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.fromPreset(AppThemePreset.iamLight),
          home: const Scaffold(
            body: SingleChildScrollView(child: AmalChallengeCard()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('শুরু'), findsOneWidget);
    expect(find.byKey(const ValueKey('challenge-see-details')), findsOneWidget);
    // "আজকের জিকির" opens the 6 cards in a sheet (the owner, 2026-12-11).
    expect(find.byKey(const ValueKey('challenge-today-dhikr')), findsOneWidget);
    expect(find.text('আজকের জিকির'), findsOneWidget);
  });
}
