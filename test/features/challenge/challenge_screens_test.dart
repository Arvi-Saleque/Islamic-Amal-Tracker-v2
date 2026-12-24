import 'package:drift/native.dart';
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
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_leaderboard.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_preview.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_server.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/domain/amal_challenge.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/presentation/amal_challenge_card.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/presentation/challenge_detail_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/routine_times/data/routine_amal_set.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/data/tracker_repository.dart';

import '../../helpers/tracker_repository_test_factory.dart';

/// Says "taken" for [taken], else keeps the name like the server would.
class _FakeServer extends ChallengeServer {
  _FakeServer(this.settings) : super(null, settings);

  final SettingsRepository settings;
  final taken = <String>{'abdullah'};
  final joined = <String>[];

  @override
  Future<ChallengeHandleProblem?> claim(String handle) async {
    final local = checkChallengeHandle(handle);
    if (local != null) return local;
    if (taken.contains(normalizeChallengeHandle(handle).toLowerCase())) {
      return ChallengeHandleProblem.taken;
    }
    await settings.setSettingValue(
      challengeHandleSettingKey,
      normalizeChallengeHandle(handle),
    );
    return null;
  }

  @override
  Future<void> join(AmalChallenge challenge, {ChallengeGroup? group}) async =>
      joined.add(challenge.id);
}

void main() {
  late AppDatabase database;
  late TrackerRepository tracker;
  late SettingsRepository settings;
  late _FakeServer server;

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
    server = _FakeServer(settings);
    await database.seedInitialData();
  });

  tearDown(() async {
    await database.close();
  });

  Widget app(Widget home, {List overrides = const []}) => ProviderScope(
    overrides: [
      settingsRepositoryProvider.overrideWithValue(settings),
      challengeServerProvider.overrideWithValue(server),
      amalChallengeServiceProvider.overrideWithValue(
        AmalChallengeService(
          tracker: tracker,
          amalSet: RoutineAmalSetService(tracker),
          settings: settings,
        ),
      ),
      ...overrides.cast(),
    ],
    child: MaterialApp(
      locale: const Locale('bn'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.fromPreset(AppThemePreset.iamLight),
      home: home,
    ),
  );

  testWidgets('join sheet: empty name, taken name, then joins', (tester) async {
    await tester.runAsync(
      () => settings.setSettingValue('challenge.niyamah_w1', '2026-12-04'),
    );
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () =>
                    showChallengeJoinSheet(context, niyamahChallenge),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.runAsync(() => Future<void>.delayed(Durations.long2));
    await tester.pumpAndSettle();
    expect(find.text('লিডারবোর্ডে আপনার নাম'), findsOneWidget);
    expect(find.text('দিনে কমপক্ষে ১০০ বার, যত খুশি'), findsNWidgets(2));
    expect(
      find.text(lookupAppLocalizations(const Locale('bn')).presetUseMiswak),
      findsOneWidget,
    );
    expect(find.text('৫ ওয়াক্ত নামাজের পর'), findsOneWidget);

    final join = find.widgetWithText(FilledButton, 'যোগ দিন');
    await tester.ensureVisible(join);
    await tester.tap(join);
    await tester.pumpAndSettle();
    expect(find.text('নাম লিখুন'), findsOneWidget);
    expect(server.joined, isEmpty);

    await tester.enterText(find.byType(TextField), 'Abdullah');
    await tester.ensureVisible(join);
    await tester.runAsync(() async {
      await tester.tap(join);
      await Future<void>.delayed(Durations.long2);
    });
    await tester.pumpAndSettle();
    expect(
      find.text(
        'এই নামটা আগে থেকেই কেউ নিয়েছে। নাম আলাদা হতে হবে, অন্য একটা লিখুন।',
      ),
      findsOneWidget,
    );
    expect(server.joined, isEmpty);

    await tester.enterText(find.byType(TextField), 'abdullah_99');
    await tester.ensureVisible(join);
    await tester.tap(join);
    // The join writes to the database: let it run until the sheet closes.
    for (var i = 0; i < 60; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      if (find.text('লিডারবোর্ডে আপনার নাম').evaluate().isEmpty) break;
    }
    expect(find.text('লিডারবোর্ডে আপনার নাম'), findsNothing);
    expect(find.text('চ্যালেঞ্জে যোগ দিয়েছেন'), findsOneWidget);
    expect(server.joined, ['niyamah_2026_12']);
    final values = await tester.runAsync(
      () async => [
        await settings.getSettingValue(challengeHandleSettingKey),
        await settings.getSettingValue('challenge.niyamah_2026_12'),
        await settings.getSettingValue('challenge.niyamah_w1'),
      ],
    );
    expect(values![0], 'abdullah_99');
    expect(values[1], isNotNull);
    expect(values[2], anyOf(isNull, isEmpty));
    // Miswak after the five prayers comes with the join (amal page).
    final amal = await tester.runAsync(
      () => tracker.getItems(TrackerSection.dailyAmal),
    );
    final miswak = [
      for (final item in amal!)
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
    // Let the snack bar go and close the streams before the test ends.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('record page has no prayers; leaderboard tab shows rank, '
      'name and summary', (tester) async {
    final day = ChallengeDay(
      date: niyamahChallenge.start,
      dhikrCounts: {
        for (final dhikr in niyamahChallenge.dhikr) dhikr.key: dhikr.dayTarget,
      },
      challenge: niyamahChallenge,
    );
    await tester.pumpWidget(
      app(
        ChallengeDetailScreen(challenge: niyamahChallenge),
        overrides: [
          challengeTodayProvider.overrideWithValue(niyamahChallenge.start),
          challengeHandleProvider.overrideWith(
            (ref) => Stream.value('আব্দুর রহমান'),
          ),
          challengeDaysProvider(
            niyamahChallenge.id,
          ).overrideWithValue(AsyncValue.data([day])),
          challengeLeaderboardSourceProvider(niyamahChallenge.id).overrideWith(
            (ref) => MemoryChallengeLeaderboardSource(
              challengePreviewBoard(myHandle: 'আব্দুর রহমান'),
              pastDays: 5,
            ),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('নামাজ'), findsNothing);
    expect(find.textContaining('ফজর', findRichText: true), findsNothing);
    expect(find.textContaining('তিন কুল', findRichText: true), findsOneWidget);

    // The "i" next to the headline opens every rule (2026-12-07).
    await tester.tap(find.byKey(const ValueKey('challenge-rules-info')));
    await tester.pumpAndSettle();
    expect(find.text('চ্যালেঞ্জের নিয়ম'), findsOneWidget);
    expect(
      find.textContaining('তিন কুল: সকালে ও সন্ধ্যায় ৩ বার করে'),
      findsOneWidget,
    );
    expect(find.text('দিন পূর্ণ'), findsWidgets);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    // A phone-sized screen (390 x 844).
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.tap(find.text('লিডারবোর্ড'));
    await tester.pumpAndSettle();
    // Summary card, podium, the first page and the pinned own bar.
    expect(find.text('আমল চ্যালেঞ্জ সপ্তাহ ১'), findsOneWidget);
    expect(find.text('১২৮'), findsOneWidget);
    expect(find.text('৪১'), findsWidgets);
    expect(find.text('উম্মে মারইয়াম'), findsOneWidget);
    expect(find.text('সবাই · ১২৮'), findsOneWidget);
    expect(find.text('আপনি · আব্দুর রহমান'), findsOneWidget);
    expect(find.text('#৭৩'), findsOneWidget);
    expect(find.text('আমাকে দেখাও'), findsOneWidget);

    // The day marks under each name have height (they were 0 tall).
    final marks = tester.getSize(
      find
          .byWidgetPredicate((w) => w.runtimeType.toString() == '_DayBars')
          .first,
    );
    expect(marks.height, 4);
    final mark = find
        .descendant(
          of: find
              .byWidgetPredicate((w) => w.runtimeType.toString() == '_DayBars')
              .first,
          matching: find.byType(DecoratedBox),
        )
        .first;
    expect(tester.getSize(mark).height, 4);

    // Page numbers, not a long list: 20 people a page.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -20000));
    await tester.pumpAndSettle();
    expect(find.text('১২৮ জনের মধ্যে ১–২০'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('পেজ ২'));
    await tester.pumpAndSettle();
    expect(find.text('উম্মে মারইয়াম'), findsNothing); // no podium
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -20000));
    await tester.pumpAndSettle();
    expect(find.text('১২৮ জনের মধ্যে ২১–৪০'), findsOneWidget);

    // "Show me" opens the own page and shows the own row.
    await tester.tap(find.text('আমাকে দেখাও'));
    await tester.pumpAndSettle();
    expect(find.text('আব্দুর রহমান (আপনি)'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -20000));
    await tester.pumpAndSettle();
    expect(find.text('১২৮ জনের মধ্যে ৬১–৮০'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('পেজ ১'));
    await tester.pumpAndSettle();

    // Only people who missed no day.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 20000));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('কোনো দিন বাদ নেই'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('কোনো দিন বাদ নেই'));
    await tester.pumpAndSettle();
    expect(find.text('উম্মে মারইয়াম'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -20000));
    await tester.pumpAndSettle();
    expect(find.text('৪১ জনের মধ্যে ১–২০'), findsOneWidget);

    // Search a name.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 20000));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('নাম খুঁজুন'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('নাম খুঁজুন'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'abdullah');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.textContaining('abdullah_99'), findsWidgets);
    expect(find.text('উম্মে মারইয়াম'), findsNothing);
  });
}
