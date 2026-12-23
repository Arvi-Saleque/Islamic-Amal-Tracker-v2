import 'dart:convert';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_write_identity.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_playlist_import.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_playlist_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_collections.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_playlist_test_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'quran_audio_fakes.dart';

/// The Playlist Phase 01 developer page: create, add, rename, duplicate,
/// and the playlists still there when the app starts again.
void main() {
  Widget app(
    _MemorySettings settings, {
    AppThemePreset theme = AppThemePreset.iamLight,
    FakeHost? host,
  }) => ProviderScope(
    overrides: [
      settingsRepositoryProvider.overrideWithValue(settings),
      quranDataProvider.overrideWith((ref) async => quran),
      if (host != null) quranAudioHostProvider.overrideWithValue(host),
      noAudioFiles,
      quranAccountKeyProvider.overrideWithValue('guest'),
    ],
    child: MaterialApp(
      locale: const Locale('bn'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.fromPreset(theme),
      home: const QuranPlaylistTestScreen(),
    ),
  );

  Future<void> typeAndOk(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('playlist-text')), text);
    await tester.tap(find.byKey(const Key('playlist-text-ok')));
    await tester.pumpAndSettle();
  }

  test('the page is on in debug builds only (or with the flag)', () {
    // Tests run in debug mode; a normal release build has neither.
    expect(quranPlaylistTestVisible, isTrue);
    expect(quranPlaylistDevToolsFlag, isFalse);
  });

  testWidgets('create, add, rename, duplicate, then survive a restart', (
    tester,
  ) async {
    final settings = _MemorySettings();
    await tester.pumpWidget(app(settings));
    await tester.pumpAndSettle();
    expect(find.text('কোনো প্লেলিস্ট নেই'), findsOneWidget);

    await tester.tap(find.byKey(const Key('playlist-new')));
    await tester.pumpAndSettle();
    await typeAndOk(tester, 'আমার তালিকা');
    expect(find.text('আমার তালিকা'), findsOneWidget);
    expect(find.text('০ টি অংশ · ০ আয়াত'), findsOneWidget);

    await tester.tap(find.text('আমার তালিকা'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('playlist-add-ref')));
    await tester.pumpAndSettle();
    await typeAndOk(tester, '2:255');
    await tester.tap(find.byKey(const Key('playlist-add-ref')));
    await tester.pumpAndSettle();
    await typeAndOk(tester, '২:২৮৫-২৮৬');
    await tester.tap(find.byKey(const Key('playlist-add-ref')));
    await tester.pumpAndSettle();
    await typeAndOk(tester, '112');
    expect(find.text('৩ টি অংশ · ৭ আয়াত'), findsOneWidget);

    // A reference outside the Quran is refused with a message.
    await tester.tap(find.byKey(const Key('playlist-add-ref')));
    await tester.pumpAndSettle();
    await typeAndOk(tester, '2:300');
    expect(find.text('আয়াত বা রেঞ্জ ঠিক নেই'), findsOneWidget);
    expect(find.text('৩ টি অংশ · ৭ আয়াত'), findsOneWidget);

    await tester.tap(find.byKey(const Key('playlist-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('নাম বদলান'));
    await tester.pumpAndSettle();
    await typeAndOk(tester, 'রাতের তালিকা');
    expect(find.text('রাতের তালিকা'), findsOneWidget);

    await tester.tap(find.byKey(const Key('playlist-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('কপি করুন'));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
    await tester.pumpAndSettle();
    expect(find.text('রাতের তালিকা'), findsOneWidget);
    expect(find.text('রাতের তালিকা (2)'), findsOneWidget);

    // The app starts again on the same saved data.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app(settings));
    await tester.pumpAndSettle();
    expect(find.text('রাতের তালিকা'), findsOneWidget);
    expect(find.text('রাতের তালিকা (2)'), findsOneWidget);
    expect(find.text('৩ টি অংশ · ৭ আয়াত'), findsNWidgets(2));
  });

  testWidgets('the sample playlist, reorder by moving, and remove', (
    tester,
  ) async {
    final settings = _MemorySettings();
    await tester.pumpWidget(app(settings, theme: AppThemePreset.iamDark));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('playlist-sample')));
    await tester.pumpAndSettle();
    expect(find.text('ঘুমানোর আগে'), findsOneWidget);
    expect(find.text('৬ টি অংশ · ৪৮ আয়াত'), findsOneWidget);

    await tester.tap(find.text('ঘুমানোর আগে'));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).last),
    );
    final store = container.read(quranPlaylistStoreProvider);
    final p = (await store.getPlaylists()).single;
    final first = p.entries.first;

    await tester.tap(find.byKey(Key('entry-remove-${first.id}')));
    await tester.pumpAndSettle();
    expect(find.text('৫ টি অংশ · ১৮ আয়াত'), findsOneWidget);

    await store.moveEntry(p.id, 4, 0);
    await tester.pumpAndSettle();
    final after = (await store.getPlaylists()).single;
    expect(after.entries.map((e) => e.surah), [114, 2, 2, 112, 113]);

    await tester.tap(find.byKey(const Key('playlist-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('প্লেলিস্ট মুছুন'));
    await tester.pumpAndSettle();
    expect(find.text('কোনো প্লেলিস্ট নেই'), findsOneWidget);
    expect(await store.getPlaylists(), isEmpty);
  });

  testWidgets('play the playlist in order, move between items, stop', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final settings = _MemorySettings();
    final engine = FakeEngine();
    final host = FakeHost(engine);
    await tester.pumpWidget(app(settings, host: host));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('playlist-sample')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ঘুমানোর আগে'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('playlist-play')));
    await tester.pumpAndSettle();
    expect(engine.loads.single.items, hasLength(52));
    expect(find.byKey(const Key('playlist-panel')), findsOneWidget);
    expect(find.textContaining('অংশ ১/৬'), findsOneWidget);
    expect(find.textContaining('বিসমিল্লাহ · আল-মুলক'), findsOneWidget);

    await tester.tap(find.byKey(const Key('playlist-next-entry')));
    await tester.pumpAndSettle();
    expect(find.textContaining('অংশ ২/৬'), findsOneWidget);
    expect(find.byIcon(Icons.graphic_eq_rounded), findsOneWidget);

    await tester.tap(find.byKey(const Key('playlist-next')));
    await tester.pumpAndSettle();
    expect(find.textContaining('অংশ ৩/৬'), findsOneWidget);

    await tester.tap(find.byKey(const Key('playlist-prev-entry')));
    await tester.pumpAndSettle();
    expect(find.textContaining('অংশ ২/৬'), findsOneWidget);

    // Tapping an item plays from it.
    await tester.dragUntilVisible(
      find.textContaining('আল-ইখলাস'),
      find.byType(ReorderableListView),
      const Offset(0, -80),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('আল-ইখলাস'));
    await tester.pumpAndSettle();
    expect(find.textContaining('অংশ ৪/৬'), findsOneWidget);

    await tester.tap(find.byKey(const Key('playlist-stop')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('playlist-panel')), findsNothing);
    expect(find.byKey(const Key('playlist-play')), findsOneWidget);
  });

  testWidgets('a collection played directly and made into a playlist', (
    tester,
  ) async {
    // A tall phone: the player panel and the list both fit.
    tester.view.physicalSize = const Size(2400, 3000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final settings = _MemorySettings();
    final at = DateTime.utc(2026, 12, 20);
    await settings.setSettingValue(
      quranCollectionsKey,
      quranCollectionsToJson([
        QuranCollection(
          id: 'c1',
          name: 'প্রিয়',
          createdAt: at,
          updatedAt: at,
          items: [
            QuranCollectionItem(ref: const QuranRef(2, 255), addedAt: at),
            QuranCollectionItem(
              ref: const QuranRef(13, 28),
              addedAt: at.add(const Duration(minutes: 1)),
            ),
            QuranCollectionItem(
              ref: const QuranRef(39, 53),
              addedAt: at.add(const Duration(minutes: 2)),
            ),
          ],
        ),
      ]),
    );
    await settings.setSettingValue(
      quranBookmarksKey,
      jsonEncode([
        {
          'id': 'b1',
          'surah': 1,
          'ayah': 1,
          'created_at': '2026-12-21T08:00:00Z',
        },
        {
          'id': 'b2',
          'surah': 2,
          'ayah': 3,
          'created_at': '2026-12-21T09:00:00Z',
        },
      ]),
    );
    final engine = FakeEngine();
    final host = FakeHost(engine);
    await tester.pumpWidget(app(settings, host: host));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('playlist-sources')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('source-collection-pick')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('প্রিয়').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('playlist-play')));
    await tester.pumpAndSettle();
    expect(find.textContaining('অংশ ১/৩'), findsOneWidget);
    expect(host.current!.value.plan!.queue!.source.isTransient, isTrue);
    // Newest first, as the collection page opens.
    expect(host.current!.value.plan!.clips.first.ref, const QuranRef(39, 53));
    expect(await settings.getSettingValue(quranPlaylistsKey), isNull);

    // Tick two, in this order, and make a playlist of them.
    await tester.tap(find.byKey(const Key('source-row-2-255')));
    await tester.tap(find.byKey(const Key('source-row-13-28')));
    await tester.pumpAndSettle();
    expect(find.text('ক্রম ১'), findsOneWidget);
    await tester.tap(find.byKey(const Key('source-create')));
    await tester.pumpAndSettle();
    await typeAndOk(tester, 'নতুন');
    expect(find.textContaining('"নতুন" তৈরি: ২টা আয়াত'), findsOneWidget);

    // Bookmarks: play all from one of them.
    await tester.tap(find.byKey(const Key('source-bookmarks')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('source-play-1-1')));
    await tester.pumpAndSettle();
    final plan = host.current!.value.plan!;
    expect(plan.queue!.source.name, 'bookmarks');
    expect(plan.clips[host.current!.value.index].ref, const QuranRef(1, 1));
  });

  testWidgets('the offline panel opens only when asked', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = _MemorySettings();
    await tester.pumpWidget(app(settings));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('playlist-sample')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ঘুমানোর আগে'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('dl-panel')), findsNothing);
    await tester.tap(find.byKey(const Key('dl-open')));
    await tester.pumpAndSettle();
    // Widget tests have no phone storage.
    expect(find.text('ফোনের স্টোরেজ পড়া যায়নি'), findsOneWidget);
  });

  testWidgets('a playlist\'s own listening settings are set and kept', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final settings = _MemorySettings();
    await tester.pumpWidget(app(settings));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('playlist-sample')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ঘুমানোর আগে'));
    await tester.pumpAndSettle();
    expect(find.textContaining('নিজের সেটিং নেই'), findsOneWidget);
    await tester.tap(find.byKey(const Key('listen-edit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('listen-ayah')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('৫').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('listen-start')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('যেখানে থেমেছিল').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('listen-save')));
    await tester.pumpAndSettle();
    final summary = tester
        .widget<Text>(find.byKey(const Key('listen-summary')))
        .data!;
    expect(summary, contains('প্রতি আয়াত ৫ বার'));
    expect(summary, contains('যেখানে থেমেছিল'));
    // Saved with the playlist.
    expect(await settings.getSettingValue('quran.audio_playlists'), contains('"listen"'));
    // Removed again: plays as before.
    await tester.tap(find.byKey(const Key('listen-edit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('listen-clear')));
    await tester.pumpAndSettle();
    expect(find.textContaining('নিজের সেটিং নেই'), findsOneWidget);
  });
}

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
  }) async {
    _values[key] = value;
    _changes.add(key);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
