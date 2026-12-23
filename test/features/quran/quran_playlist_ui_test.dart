import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_write_identity.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_playlist_import.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_playlist_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio_playback.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_playlist.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_playlists_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'quran_audio_fakes.dart';

/// Playlist Phase 06 (docs/notes/quran-playlist.md): the real playlist
/// screens.
void main() {
  late _MemorySettings settings;
  late FakeHost host;

  Widget app({AppThemePreset theme = AppThemePreset.iamLight}) => ProviderScope(
    overrides: [
      settingsRepositoryProvider.overrideWithValue(settings),
      quranDataProvider.overrideWith((ref) async => quran),
      quranAudioHostProvider.overrideWithValue(host),
      noAudioFiles,
      quranAccountKeyProvider.overrideWithValue('guest'),
    ],
    child: MaterialApp(
      locale: const Locale('bn'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.fromPreset(theme),
      home: const QuranPlaylistsScreen(),
    ),
  );

  Future<void> tall(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2700);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    settings = _MemorySettings();
    host = FakeHost(FakeEngine());
  });

  QuranPlaylistStore store(WidgetTester tester) => ProviderScope.containerOf(
    tester.element(find.byType(QuranPlaylistsScreen, skipOffstage: false)),
  ).read(quranPlaylistStoreProvider);

  Future<void> create(WidgetTester tester, String name) async {
    await tester.tap(find.text('নতুন প্লেলিস্ট').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('playlist-name-field')), name);
    await tester.tap(find.byKey(const Key('playlist-name-save')));
    await tester.pumpAndSettle();
  }

  testWidgets('empty, then made, filled and listed', (tester) async {
    await tall(tester);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('playlists-empty')), findsOneWidget);

    // A name is needed; the refusal shows in the dialog.
    await tester.tap(find.text('নতুন প্লেলিস্ট').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('playlist-name-save')));
    await tester.pumpAndSettle();
    expect(find.text('প্লেলিস্টের একটা নাম দিন'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('playlist-name-field')),
      'ঘুমানোর আগে',
    );
    await tester.tap(find.byKey(const Key('playlist-name-save')));
    await tester.pumpAndSettle();

    // Its page opens, empty.
    expect(find.byKey(const Key('playlist-title')), findsOneWidget);
    expect(find.byKey(const Key('playlist-no-items')), findsOneWidget);

    // A whole surah: Al-Mulk picked from the surah list.
    await tester.tap(find.byKey(const Key('playlist-add-item')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('playlist-entry-surah')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '67');
    await tester.pumpAndSettle();
    await tester.tap(find.text('আল-মুলক').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('playlist-entry-save')));
    await tester.pumpAndSettle();

    // Then 2:285–286 in their own ayah boxes; a reversed pair is refused.
    await tester.tap(find.byKey(const Key('playlist-add-item')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('playlist-entry-surah')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '2');
    await tester.pumpAndSettle();
    await tester.tap(find.text('আল-বাকারা').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('playlist-entry-some')));
    await tester.pumpAndSettle();
    final boxes = find.descendant(
      of: find.byKey(const Key('playlist-entry-from')),
      matching: find.byType(TextField),
    );
    final toBox = find.descendant(
      of: find.byKey(const Key('playlist-entry-to')),
      matching: find.byType(TextField),
    );
    await tester.enterText(boxes, '২৮৬');
    await tester.enterText(toBox, '২৮৫');
    await tester.pump();
    expect(find.text('শুরু আয়াত শেষ আয়াতের পরে হতে পারে না'), findsOneWidget);
    await tester.enterText(boxes, '২৮৫');
    await tester.enterText(toBox, '২৮৬');
    await tester.pump();
    await tester.tap(find.byKey(const Key('playlist-entry-save')));
    await tester.pumpAndSettle();

    final p = (await store(tester).getPlaylists()).single;
    expect(p.entries.map((e) => e.kind), [
      QuranPlaylistEntryKind.surah,
      QuranPlaylistEntryKind.range,
    ]);
    expect(p.entries.last.start, const QuranRef(2, 285));
    expect(find.text('আল-মুলক'), findsOneWidget);
    expect(find.textContaining('সম্পূর্ণ সূরা · ৩০ আয়াত'), findsOneWidget);
    expect(find.textContaining('২৮৫–২৮৬'), findsOneWidget);
    expect(find.textContaining('২টি অংশ · ৩২ আয়াত'), findsWidgets);
    // Offline: widget tests have no phone storage.
    expect(find.text('ফোনের স্টোরেজ পড়া যায়নি'), findsOneWidget);

    // Back on the list: the card with its counts.
    await tester.tap(find.byTooltip('ফিরে যান').first);
    await tester.pumpAndSettle();
    expect(find.text('ঘুমানোর আগে'), findsOneWidget);
    expect(find.textContaining('২টি অংশ · ৩২ আয়াত'), findsOneWidget);
  });

  testWidgets('its own settings show on its page and its card', (tester) async {
    await tall(tester);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await create(tester, 'মুখস্থ অনুশীলন');
    expect(
      find.text('প্লেয়ারের সেটিংয়ে, একবার, শুরু থেকে বাজবে'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('playlist-settings')));
    await tester.pumpAndSettle();
    // Each ayah 5 times, a pause as long as the ayah, where it stopped.
    await tester.tap(find.byKey(const Key('playlist-set-ayah-3')));
    await tester.tap(find.byKey(const Key('playlist-set-gap-5')));
    await tester.dragUntilVisible(
      find.byKey(const Key('playlist-set-start-1')),
      find.byType(ListView).last,
      const Offset(0, -200),
    );
    await tester.tap(find.byKey(const Key('playlist-set-start-1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('playlist-set-save')));
    await tester.pumpAndSettle();
    final p = (await store(tester).getPlaylists()).single;
    expect(
      p.listening,
      const QuranPlaylistListening(
        ayahPlays: 5,
        gap: QuranGapMode.adaptive,
        start: QuranPlaylistStart.lastPlace,
      ),
    );
    expect(find.text('প্রতি আয়াত ৫ বার'), findsOneWidget);
    expect(find.text('বিরতি: আয়াতের সমান সময়'), findsOneWidget);
    expect(find.text('যেখানে থেমেছিল সেখান থেকে'), findsOneWidget);
    await tester.tap(find.byTooltip('ফিরে যান').first);
    await tester.pumpAndSettle();
    expect(find.text('প্রতি আয়াত ৫ বার'), findsOneWidget);
    // Back to the player's settings.
    await tester.tap(find.text('মুখস্থ অনুশীলন'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('playlist-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('playlist-set-plain')));
    await tester.pumpAndSettle();
    expect((await store(tester).getPlaylists()).single.listening, isNull);
  });

  testWidgets('play, the item playing, remove with undo, reorder', (
    tester,
  ) async {
    await tall(tester);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final s = store(tester);
    final p = await s.createPlaylist('সকালের আমল');
    await s.addAyah(p.id, const QuranRef(2, 255));
    await s.addSurah(p.id, 112);
    await s.addSurah(p.id, 113);
    await tester.pumpAndSettle();

    // ▶ on the card plays it.
    await tester.tap(find.byKey(Key('playlist-card-play-${p.id}')));
    await tester.pumpAndSettle();
    expect(host.current!.value.plan!.queue!.playlistId, p.id);
    expect(find.text('এখন বাজছে'), findsOneWidget);

    await tester.tap(find.text('সকালের আমল'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('playlist-now')), findsOneWidget);
    // Tap an item: plays from it.
    await tester.tap(find.byKey(const Key('playlist-entry-1')));
    await tester.pumpAndSettle();
    expect(
      host.current!.value.plan!.clips[host.current!.value.index].ref.surah,
      112,
    );

    // Remove one, then undo: it is back in its place.
    await tester.tap(find.byKey(const Key('playlist-entry-menu-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('প্লেলিস্ট থেকে সরান'));
    await tester.pumpAndSettle();
    expect((await s.getPlaylist(p.id))!.entries, hasLength(2));
    await tester.tap(find.text('ফিরিয়ে আনুন'));
    await tester.pumpAndSettle();
    final back = (await s.getPlaylist(p.id))!.entries;
    expect(back.map((e) => e.start.surah), [2, 112, 113]);

    // Drag the last one to the top.
    await tester.drag(
      find.byIcon(Icons.drag_indicator_rounded).last,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect((await s.getPlaylist(p.id))!.entries.first.start.surah, isNot(2));
  });

  testWidgets('rename, copy and delete with undo', (tester) async {
    await tall(tester);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final s = store(tester);
    final p = await s.createPlaylist('এক');
    await s.addSurah(p.id, 112);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(Key('playlist-menu-${p.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('নাম বদলান'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('playlist-name-field')), 'দুই');
    await tester.tap(find.byKey(const Key('playlist-name-save')));
    await tester.pumpAndSettle();
    expect(find.text('দুই'), findsOneWidget);

    await tester.tap(find.byKey(Key('playlist-menu-${p.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('কপি করুন'));
    await tester.pumpAndSettle();
    expect(await s.getPlaylists(), hasLength(2));

    await tester.tap(find.byKey(Key('playlist-menu-${p.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('প্লেলিস্ট মুছুন'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'শুধু প্লেলিস্টটি মুছবে। ডাউনলোড করা তিলাওয়াত, বুকমার্ক আর কালেকশন থাকবে।',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('playlist-delete-yes')));
    await tester.pumpAndSettle();
    expect((await s.getPlaylists()).map((x) => x.id), isNot(contains(p.id)));
    await tester.tap(find.text('ফিরিয়ে আনুন'));
    await tester.pumpAndSettle();
    final again = await s.getPlaylists();
    expect(again.first.id, p.id);
    expect(again.first.entries, hasLength(1));
  });

  testWidgets('dark theme draws the pages', (tester) async {
    await tall(tester);
    await tester.pumpWidget(app(theme: AppThemePreset.iamDark));
    await tester.pumpAndSettle();
    final s = store(tester);
    final p = await s.createPlaylist('রাত');
    await s.addSurah(p.id, 67);
    await tester.pumpAndSettle();
    await tester.tap(find.text('রাত'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('playlist-hero')), findsOneWidget);
    expect(tester.takeException(), isNull);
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
