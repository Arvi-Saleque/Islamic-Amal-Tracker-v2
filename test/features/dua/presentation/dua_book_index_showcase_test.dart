import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/application/showcase_tour_controller.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/application/showcase_tour_providers.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/data/local_showcase_tour_storage.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/data/showcase_tour_storage.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_config.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_id.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/presentation/iam_showcase_scope.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/dua/domain/models/dua_book_hierarchy.dart';
import 'package:islamic_amal_tracker_v2/src/features/dua/presentation/dua_book_index_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/dua/presentation/dua_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/dua/presentation/providers/dua_books_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/dua/presentation/providers/selected_dua_filter_controller.dart';
import 'package:islamic_amal_tracker_v2/src/features/dua/presentation/widgets/dua_book_index_showcase.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TestShowcaseTourController extends ShowcaseTourController {
  TestShowcaseTourController(ShowcaseTourStorage storage)
    : super(storage: storage, enableAutoStart: true);

  int startTourIfNeededCount = 0;
  int startTourCount = 0;
  bool? allKeysMountedAtAutoStart;
  bool? lastForce;
  ShowcaseTourId? lastTourId;

  @override
  Future<void> startTourIfNeeded(
    BuildContext context,
    ShowcaseTourConfig config,
  ) async {
    startTourIfNeededCount++;
    allKeysMountedAtAutoStart = config.steps.every(
      (step) => step.key.currentContext != null,
    );
  }

  @override
  Future<void> startTour(
    BuildContext context,
    ShowcaseTourConfig config, {
    bool force = false,
  }) async {
    startTourCount++;
    lastForce = force;
    lastTourId = config.tourId;
  }
}

void main() {
  final testTheme = AppTheme.fromPreset(AppThemePreset.iamLight);

  final dummyEntry = DuaEntry(
    id: 'dua_1',
    categoryId: 'quranic_praise',
    sortOrder: 1,
    title: 'Test Dua',
    arabicText: 'الحمد لله',
    transliteration: 'Alhamdulillah',
    englishMeaning: 'Praise be to Allah',
    banglaMeaning: 'সকল প্রশংসা আল্লাহর জন্য',
    sourceReference: 'Quran 1:2',
    benefitNote: '',
    isDefault: true,
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
  );

  final dummyGroup = DuaIndexGroup(
    id: 'group_1',
    title: 'Praise',
    subtitle: '1 Dua',
    icon: Icons.star,
    entries: [dummyEntry],
    isLocked: false,
    category: DuaCategory(
      id: 'quranic_praise',
      nameEn: 'Praise',
      nameBn: 'প্রশংসা',
      iconKey: 'star',
      colorToken: 'primary',
      sortOrder: 1,
      isDefault: true,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ),
  );

  final dummyQuranicBook = DuaBook(
    id: '__collection_quranic__',
    titleBuilder: (c) => 'Quranic Duas',
    subtitleBuilder: (c) => 'From the Holy Quran',
    icon: Icons.menu_book,
    totalDuas: 1,
    groups: [dummyGroup],
  );

  group('DuaBookIndexShowcase configuration', () {
    testWidgets('Quranic book configuration has 8 steps', (tester) async {
      late BuildContext testContext;

      await tester.pumpWidget(
        MaterialApp(
          theme: testTheme,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              testContext = context;
              return const SizedBox();
            },
          ),
        ),
      );

      final config = DuaBookIndexShowcase.config(
        testContext,
        isQuranicBook: true,
      );

      expect(config.tourId, ShowcaseTourId.duaBookIndex);
      expect(config.steps.length, 8);
      expect(config.steps.map((s) => s.key), [
        DuaBookIndexShowcase.headerKey,
        DuaBookIndexShowcase.favoriteProgressKey,
        DuaBookIndexShowcase.searchKey,
        DuaBookIndexShowcase.searchScopeKey,
        DuaBookIndexShowcase.quranicSurahFilterKey,
        DuaBookIndexShowcase.quranicCategoryFilterKey,
        DuaBookIndexShowcase.expandableSectionKey,
        DuaBookIndexShowcase.duaItemKey,
      ]);
    });

    testWidgets('Non-Quranic book configuration has 6 steps', (tester) async {
      late BuildContext testContext;

      await tester.pumpWidget(
        MaterialApp(
          theme: testTheme,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              testContext = context;
              return const SizedBox();
            },
          ),
        ),
      );

      final config = DuaBookIndexShowcase.config(
        testContext,
        isQuranicBook: false,
      );

      expect(config.steps.length, 6);
      expect(config.steps.map((s) => s.key), [
        DuaBookIndexShowcase.headerKey,
        DuaBookIndexShowcase.favoriteProgressKey,
        DuaBookIndexShowcase.searchKey,
        DuaBookIndexShowcase.searchScopeKey,
        DuaBookIndexShowcase.expandableSectionKey,
        DuaBookIndexShowcase.duaItemKey,
      ]);
    });

    testWidgets('Bengali localization returns correct text', (tester) async {
      late BuildContext testContext;

      await tester.pumpWidget(
        MaterialApp(
          theme: testTheme,
          locale: const Locale('bn'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              testContext = context;
              return const SizedBox();
            },
          ),
        ),
      );

      final config = DuaBookIndexShowcase.config(
        testContext,
        isQuranicBook: true,
      );
      expect(config.steps[0].title, 'বইয়ের পরিচিতি');
      expect(config.steps[1].title, 'প্রিয় দোয়ার অগ্রগতি');
      expect(config.steps[2].title, 'বইয়ের ভেতরের সার্চ');
      expect(config.steps[3].title, 'সার্চের ক্ষেত্র নির্বাচন');
    });
  });

  group('DuaBookIndexShowcase mounting and lifecycle', () {
    testWidgets('All targets mount for Quranic book and tour starts', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final tourController = TestShowcaseTourController(
        LocalShowcaseTourStorage(prefs),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            showcaseTourControllerProvider.overrideWithValue(tourController),
            duaStatesProvider.overrideWith(
              (ref) => Stream.value(<DuaUserState>[]),
            ),
            duaReminderRulesProvider.overrideWith(
              (ref) => Stream.value(<ReminderRule>[]),
            ),
          ],
          child: MaterialApp(
            theme: testTheme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: IamShowcaseScope(
              child: DuaBookIndexScreen(book: dummyQuranicBook),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(DuaBookIndexShowcase.headerKey.currentContext, isNotNull);
      expect(
        DuaBookIndexShowcase.favoriteProgressKey.currentContext,
        isNotNull,
      );
      expect(DuaBookIndexShowcase.searchKey.currentContext, isNotNull);
      expect(DuaBookIndexShowcase.searchScopeKey.currentContext, isNotNull);
      expect(
        DuaBookIndexShowcase.quranicSurahFilterKey.currentContext,
        isNotNull,
      );
      expect(
        DuaBookIndexShowcase.quranicCategoryFilterKey.currentContext,
        isNotNull,
      );
      expect(
        DuaBookIndexShowcase.expandableSectionKey.currentContext,
        isNotNull,
      );
      expect(DuaBookIndexShowcase.duaItemKey.currentContext, isNotNull);

      expect(tourController.startTourIfNeededCount, 1);
      expect(tourController.allKeysMountedAtAutoStart, isTrue);
    });
  });

  group('Dua book index App Guide replay navigation', () {
    testWidgets(
      'pending replay opens the loaded Quranic book exactly once and starts the forced tour',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final tourController = TestShowcaseTourController(
          LocalShowcaseTourStorage(prefs),
        );
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            showcaseTourControllerProvider.overrideWithValue(tourController),
            duaBooksProvider.overrideWithValue(
              AsyncValue.data([dummyQuranicBook]),
            ),
            duaCategoriesProvider.overrideWith(
              (ref) => Stream.value(<DuaCategory>[]),
            ),
            duaEntriesProvider.overrideWith(
              (ref) => Stream.value(<DuaEntry>[]),
            ),
            duaStatesProvider.overrideWith(
              (ref) => Stream.value(<DuaUserState>[]),
            ),
            duaReminderRulesProvider.overrideWith(
              (ref) => Stream.value(<ReminderRule>[]),
            ),
          ],
        );
        addTearDown(container.dispose);
        container
            .read(pendingShowcaseReplayProvider.notifier)
            .queueReplay(ShowcaseTourId.duaBookIndex);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: testTheme,
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const IamShowcaseScope(child: DuaScreen()),
            ),
          ),
        );

        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(
          find.byType(DuaBookIndexScreen, skipOffstage: false),
          findsOneWidget,
        );
        expect(container.read(pendingShowcaseReplayProvider), isNull);
        expect(tourController.startTourCount, 1);
        expect(tourController.lastForce, isTrue);
        expect(tourController.lastTourId, ShowcaseTourId.duaBookIndex);
      },
    );

    testWidgets('normal Dua page visit does not auto-open a book', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final tourController = TestShowcaseTourController(
        LocalShowcaseTourStorage(prefs),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            showcaseTourControllerProvider.overrideWithValue(tourController),
            duaBooksProvider.overrideWithValue(
              AsyncValue.data([dummyQuranicBook]),
            ),
            duaCategoriesProvider.overrideWith(
              (ref) => Stream.value(<DuaCategory>[]),
            ),
            duaEntriesProvider.overrideWith(
              (ref) => Stream.value(<DuaEntry>[]),
            ),
            duaStatesProvider.overrideWith(
              (ref) => Stream.value(<DuaUserState>[]),
            ),
            duaReminderRulesProvider.overrideWith(
              (ref) => Stream.value(<ReminderRule>[]),
            ),
          ],
          child: MaterialApp(
            theme: testTheme,
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const IamShowcaseScope(child: DuaScreen()),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(DuaBookIndexScreen), findsNothing);
      expect(tourController.startTourCount, 0);
    });

    testWidgets('missing Quranic book keeps the replay pending without crash', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final tourController = TestShowcaseTourController(
        LocalShowcaseTourStorage(prefs),
      );
      final nonQuranicBook = DuaBook(
        id: '__collection_masnun__',
        titleBuilder: (context) => 'Masnun Duas',
        subtitleBuilder: (context) => 'Daily Duas',
        icon: Icons.auto_awesome_mosaic_rounded,
        totalDuas: 1,
        groups: [dummyGroup],
      );
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          showcaseTourControllerProvider.overrideWithValue(tourController),
          duaBooksProvider.overrideWithValue(AsyncValue.data([nonQuranicBook])),
          duaCategoriesProvider.overrideWith(
            (ref) => Stream.value(<DuaCategory>[]),
          ),
          duaEntriesProvider.overrideWith((ref) => Stream.value(<DuaEntry>[])),
          duaStatesProvider.overrideWith(
            (ref) => Stream.value(<DuaUserState>[]),
          ),
          duaReminderRulesProvider.overrideWith(
            (ref) => Stream.value(<ReminderRule>[]),
          ),
        ],
      );
      addTearDown(container.dispose);
      container
          .read(pendingShowcaseReplayProvider.notifier)
          .queueReplay(ShowcaseTourId.duaBookIndex);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: testTheme,
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const IamShowcaseScope(child: DuaScreen()),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(DuaBookIndexScreen), findsNothing);
      expect(
        container.read(pendingShowcaseReplayProvider),
        ShowcaseTourId.duaBookIndex,
      );
      expect(tourController.startTourCount, 0);
    });
  });
}
