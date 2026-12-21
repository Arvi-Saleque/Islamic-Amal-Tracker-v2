import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_write_identity.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_translation_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_translation.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_collection_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_collections_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_reader_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_bookmark_actions.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_saved_home.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';

import 'quran_fixture.dart';

/// app_settings kept in memory, so the real store runs in widget tests.
class _MemorySettings implements SettingsRepository {
  final _values = <String, String>{};
  final _changes = StreamController<String>.broadcast();

  @override
  Future<String?> getSettingValue(String key) async => _values[key];

  @override
  Stream<String?> watchSettingValue(String key) async* {
    yield _values[key];
    yield* _changes.stream.where((k) => k == key).map((k) => _values[k]);
  }

  @override
  Future<void> setSettingValue(
    String key,
    String value, {
    SyncWriteIntent intent = SyncWriteIntent.userEdit,
  }) => setSettingValuesAtomic({key: value});

  @override
  Future<void> setSettingValuesAtomic(
    Map<String, String> values, {
    SyncWriteIntent intent = SyncWriteIntent.userEdit,
  }) async {
    _values.addAll(values);
    values.keys.forEach(_changes.add);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

late QuranReaderStore _store;

void _phone(WidgetTester tester, {Size size = const Size(390, 844)}) {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<AppLocalizations> _bn() =>
    AppLocalizations.delegate.load(const Locale('bn'));

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  AppThemePreset preset = AppThemePreset.iamLight,
}) async {
  final data = fixtureQuran();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        quranDataProvider.overrideWith((ref) async => data),
        quranReaderStoreProvider.overrideWithValue(_store),
        quranReaderPrefsProvider.overrideWith(
          (ref) => Stream.value(const QuranReaderPrefs(keepScreenOn: false)),
        ),
        quranShownTranslationsProvider.overrideWithValue([
          QuranTranslation(
            info: quranTranslationBnZakaria,
            texts: [for (var i = 0; i < data.ayahCount; i++) 'অর্থ $i'],
            notice: '',
          ),
        ]),
        arabicFontSettingsProvider.overrideWith(
          (ref) => Stream.value(ArabicFontSettings.defaults),
        ),
      ],
      child: MaterialApp(
        locale: const Locale('bn'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.fromPreset(preset),
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 6));
}

void main() {
  setUp(() => _store = QuranReaderStore(_MemorySettings()));

  for (final preset in [AppThemePreset.iamLight, AppThemePreset.iamDark]) {
    testWidgets('screen 01: one tap bookmarks; a second tap manages, never '
        'removes ($preset)', (tester) async {
      _phone(tester);
      await _pump(
        tester,
        const QuranReaderScreen(start: QuranRef(1, 2)),
        preset: preset,
      );
      final bn = await _bn();

      final add = find.byTooltip(bn.quranBookmarkAdd).first;
      await tester.ensureVisible(add);
      await tester.pumpAndSettle();
      await tester.tap(add);
      await tester.pumpAndSettle();
      expect((await _store.getBookmarks()), hasLength(1));
      expect(find.text(bn.quranBookmarkAdded), findsOneWidget);
      expect(find.text(bn.quranAddToCollection), findsOneWidget);
      expect(find.byIcon(Icons.bookmark_rounded), findsOneWidget);

      // The filled icon opens the small sheet.
      await tester.tap(find.byIcon(Icons.bookmark_rounded));
      await tester.pumpAndSettle();
      expect(find.text(bn.quranChangeCollections), findsOneWidget);
      expect(await _store.getBookmarks(), hasLength(1));

      // Remove asks first; cancel keeps it.
      await tester.tap(find.text(bn.quranBookmarkRemove));
      await tester.pumpAndSettle();
      expect(find.text(bn.quranBookmarkRemoveTitle), findsOneWidget);
      await tester.tap(find.text(bn.cancel));
      await tester.pumpAndSettle();
      expect(await _store.getBookmarks(), hasLength(1));
      expect(tester.takeException(), isNull);
      await _close(tester);
    });
  }

  testWidgets('screens 02-03: first time offers collections; only the '
      'ticked ones are made, and the ayah goes in them', (tester) async {
    _phone(tester);
    await _pump(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () =>
                  showQuranBookmarkSaved(context, const QuranRef(1, 2)),
              child: const Text('go'),
            ),
          ),
        ),
      ),
    );
    final bn = await _bn();
    await _store.addBookmark(const QuranRef(1, 2));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, bn.quranAddToCollection),
    );
    await tester.pumpAndSettle();

    expect(find.text(bn.quranSuggestedCollectionsHint), findsOneWidget);
    await tester.tap(find.text(bn.quranSuggestFavourite));
    await tester.tap(find.text(bn.quranSuggestMemorize));
    await tester.pump();
    expect(find.text(bn.quranCollectionsSelected('২')), findsOneWidget);
    await tester.tap(find.text(bn.quranSaveChoice));
    await tester.pumpAndSettle();

    final list = await _store.getCollections();
    expect(list.map((c) => c.name), [
      bn.quranSuggestFavourite,
      bn.quranSuggestMemorize,
    ]);
    expect(list.every((c) => c.contains(const QuranRef(1, 2))), isTrue);
    expect(find.text(bn.quranSavedToCollections('২')), findsOneWidget);

    // Screen 03 inside the same sheet: create waits for a name, a taken
    // name is refused, a new one comes back ticked.
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, bn.quranAddToCollection),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(bn.quranNewCollection));
    await tester.pumpAndSettle();
    FilledButton create() => tester.widget<FilledButton>(
      find.ancestor(
        of: find.text(bn.quranCreate),
        matching: find.byWidgetPredicate((w) => w is FilledButton),
      ),
    );
    expect(create().onPressed, isNull);
    await tester.enterText(find.byType(TextField), bn.quranSuggestFavourite);
    await tester.pump();
    expect(find.text(bn.quranCollectionNameTaken), findsOneWidget);
    expect(create().onPressed, isNull);
    await tester.enterText(find.byType(TextField), 'অনুপ্রেরণা');
    await tester.pump();
    expect(find.text('অনুপ্রেরণা'), findsWidgets);
    await tester.tap(find.byIcon(Icons.star_border_rounded));
    await tester.tap(find.text(bn.quranCreate));
    await tester.pumpAndSettle();
    expect(find.text(bn.quranCollectionsSelected('৩')), findsOneWidget);
    await tester.tap(find.text(bn.quranSaveChoice));
    await tester.pumpAndSettle();
    expect(
      (await _store.getCollections()).where(
        (c) => c.contains(const QuranRef(1, 2)),
      ),
      hasLength(3),
    );
    expect(tester.takeException(), isNull);
    await _close(tester);
  });

  for (final preset in [AppThemePreset.iamLight, AppThemePreset.iamDark]) {
    testWidgets('screens 06-08: home, my collections, one collection '
        '($preset)', (tester) async {
      _phone(tester, size: const Size(320, 640));
      final fav = (await _store.createCollection(name: 'প্রিয় আয়াত'))!;
      await _store.createCollection(name: 'খালি');
      await _store.addToCollection(fav.id, [const QuranRef(1, 2)]);
      await _store.addBookmark(const QuranRef(2, 2));
      final bn = await _bn();

      // 06: the home's cards, search and the collection tag.
      await _pump(
        tester,
        Scaffold(
          body: SingleChildScrollView(child: QuranSavedHome(onOpen: (_) {})),
        ),
        preset: preset,
      );
      expect(find.text(bn.quranBookmarkedAyahs), findsOneWidget);
      expect(find.text('অর্থ 1'), findsOneWidget);
      expect(find.text('অর্থ 4'), findsOneWidget);
      expect(find.text('প্রিয় আয়াত'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'ফাতিহা');
      await tester.pumpAndSettle();
      expect(find.text('অর্থ 1'), findsOneWidget);
      expect(find.text('অর্থ 4'), findsNothing);
      expect(tester.takeException(), isNull);

      // 07: cards with the last ayah added, or the empty line.
      await _pump(tester, const QuranCollectionsScreen(), preset: preset);
      expect(find.text(bn.quranCollectionsCount('২')), findsOneWidget);
      expect(find.text(bn.quranCollectionEmpty), findsOneWidget);
      expect(find.textContaining(bn.quranLastAdded('').trim()), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 08: the ayah with "পড়ুন"; out of the collection, still bookmarked.
      await _pump(tester, QuranCollectionScreen(id: fav.id), preset: preset);
      expect(find.text(bn.quranReadAyah), findsOneWidget);
      expect(find.text(bn.quranAddAyahs), findsOneWidget);
      await tester.tap(find.byIcon(Icons.more_horiz_rounded).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(bn.quranRemoveFromCollection));
      await tester.pumpAndSettle();
      expect((await _store.getCollections()).first.count, 0);
      expect(await _store.getBookmarks(), hasLength(2));
      expect(tester.takeException(), isNull);
      await _close(tester);
    });
  }

  testWidgets('deleting a collection asks first and keeps the bookmarks', (
    tester,
  ) async {
    _phone(tester);
    final fav = (await _store.createCollection(name: 'প্রিয় আয়াত'))!;
    await _store.addToCollection(fav.id, [const QuranRef(1, 2)]);
    final bn = await _bn();
    await _pump(tester, const QuranCollectionsScreen());
    await tester.tap(find.byIcon(Icons.more_horiz_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text(bn.quranDeleteAction));
    await tester.pumpAndSettle();
    expect(find.text(bn.quranDeleteCollectionBody), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, bn.quranDeleteAction));
    await tester.pumpAndSettle();
    expect(await _store.getCollections(), isEmpty);
    expect(await _store.getBookmarks(), hasLength(1));
    expect(find.text(bn.quranNoCollectionsTitle), findsOneWidget);
    await _close(tester);
  });
}
