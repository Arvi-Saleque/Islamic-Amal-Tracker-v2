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
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_translation_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_playlist.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_collection_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_add_to_playlist_sheet.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'quran_audio_fakes.dart';

/// Playlist Phase 06, part 2 (docs/notes/quran-playlist.md): adding to a
/// playlist from the ayah menu, the reader, bookmarks and collections, and
/// listening to a collection or the bookmarks directly.
void main() {
  late _MemorySettings settings;
  late QuranReaderStore reader;
  late FakeHost host;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    settings = _MemorySettings();
    reader = QuranReaderStore(settings);
    host = FakeHost(FakeEngine());
  });

  Future<void> pump(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(1200, 2700);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(settings),
          quranDataProvider.overrideWith((ref) async => quran),
          quranReaderStoreProvider.overrideWithValue(reader),
          quranAudioHostProvider.overrideWithValue(host),
          quranAccountKeyProvider.overrideWithValue('guest'),
          quranShownTranslationsProvider.overrideWithValue(const []),
          quranReaderPrefsProvider.overrideWith(
            (ref) => Stream.value(const QuranReaderPrefs(keepScreenOn: false)),
          ),
          arabicFontSettingsProvider.overrideWith(
            (ref) => Stream.value(ArabicFontSettings.defaults),
          ),
          noAudioFiles,
        ],
        child: MaterialApp(
          locale: const Locale('bn'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.fromPreset(AppThemePreset.iamLight),
          home: home,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  QuranPlaylistStore store(WidgetTester tester) => ProviderScope.containerOf(
    tester.element(find.byType(MaterialApp)),
  ).read(quranPlaylistStoreProvider);

  Widget harness(List<QuranRef> refs) => Scaffold(
    body: Builder(
      builder: (context) => Center(
        child: TextButton(
          key: const Key('open-add'),
          onPressed: () =>
              unawaited(showQuranAddAyahsToPlaylist(context, refs)),
          child: const Text('add'),
        ),
      ),
    ),
  );

  testWidgets('into a playlist there, all at once, then open it', (
    tester,
  ) async {
    await pump(tester, harness(const [QuranRef(2, 255), QuranRef(13, 28)]));
    final s = store(tester);
    final a = await s.createPlaylist('প্রিয়');
    await s.addSurah(a.id, 112);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('open-add')));
    await tester.pumpAndSettle();
    expect(find.text('২ আয়াত'), findsOneWidget);
    await tester.tap(find.byKey(Key('add-to-playlist-${a.id}')));
    await tester.pumpAndSettle();
    final entries = (await s.getPlaylist(a.id))!.entries;
    expect(entries.map((e) => e.start), const [
      QuranRef(112, 1),
      QuranRef(2, 255),
      QuranRef(13, 28),
    ]);
    expect(find.text('“প্রিয়”-এ যোগ হয়েছে'), findsOneWidget);
    await tester.tap(find.text('খুলুন'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('playlist-title')), findsOneWidget);
  });

  testWidgets('into a new playlist named in the sheet', (tester) async {
    await pump(tester, harness(const [QuranRef(2, 255)]));
    await tester.tap(find.byKey(const Key('open-add')));
    await tester.pumpAndSettle();
    expect(find.textContaining('২৫৫'), findsWidgets);
    await tester.tap(find.byKey(const Key('add-to-playlist-new')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('playlist-name-field')),
      'সকালের আমল',
    );
    await tester.tap(find.byKey(const Key('playlist-name-save')));
    await tester.pumpAndSettle();
    final list = await store(tester).getPlaylists();
    expect(list.single.name, 'সকালের আমল');
    expect(list.single.entries.single.kind, QuranPlaylistEntryKind.ayah);
    expect(list.single.entries.single.start, const QuranRef(2, 255));
  });

  testWidgets('a collection: listen to all directly, or add it whole', (
    tester,
  ) async {
    final c = (await reader.createCollection(name: 'আমার প্রিয় আয়াত'))!;
    await reader.addToCollection(c.id, const [QuranRef(2, 255)]);
    await reader.addToCollection(c.id, const [
      QuranRef(94, 5),
    ], now: DateTime.now().add(const Duration(minutes: 1)));
    await pump(tester, QuranCollectionScreen(id: c.id));

    await tester.tap(find.byKey(const Key('listen-all')));
    await tester.pumpAndSettle();
    final plan = host.current!.value.plan!;
    expect(plan.queue!.source, QuranAudioQueueSource.collection);
    // As the page shows them: newest first.
    expect(plan.clips.first.ref, const QuranRef(94, 5));
    expect(await store(tester).getPlaylists(), isEmpty);

    await tester.tap(find.byKey(const Key('listen-all-add')));
    await tester.pumpAndSettle();
    expect(find.text('আমার প্রিয় আয়াত'), findsWidgets);
    await tester.tap(find.byKey(const Key('add-to-playlist-new')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('playlist-name-field')),
      'প্রিয় আয়াত শোনা',
    );
    await tester.tap(find.byKey(const Key('playlist-name-save')));
    await tester.pumpAndSettle();
    final p = (await store(tester).getPlaylists()).single;
    expect(p.entries.map((e) => e.start), const [
      QuranRef(94, 5),
      QuranRef(2, 255),
    ]);
    // The collection is unchanged.
    expect((await reader.getCollections()).single.count, 2);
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
