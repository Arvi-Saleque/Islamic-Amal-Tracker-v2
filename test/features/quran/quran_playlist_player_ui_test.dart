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
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_playlist_player.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_playlist_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_prefs.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_playlist.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_audio_player_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_audio_ui_common.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_audio_mini_player.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'quran_audio_fakes.dart';

/// Playlist Phase 06, part 3 (docs/notes/quran-playlist.md): a playlist
/// in the mini player and the full player.
void main() {
  late _MemorySettings settings;
  late FakeHost host;

  setUp(() {
    QuranAudioUi.fullPlayerOpen.value = 0;
    SharedPreferences.setMockInitialValues({});
    settings = _MemorySettings();
    host = FakeHost(FakeEngine());
  });

  Future<ProviderContainer> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2700);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    // The playing equalizer moves forever; tests settle with it still.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(settings),
          quranDataProvider.overrideWith((ref) async => quran),
          quranAudioHostProvider.overrideWithValue(host),
          quranAccountKeyProvider.overrideWithValue('guest'),
          quranAudioDownloadedProvider.overrideWith(
            (ref) async => const QuranAudioDownloaded(),
          ),
          quranReaderPrefsProvider.overrideWith(
            (ref) => Stream.value(const QuranReaderPrefs()),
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
          home: QuranMiniPlayerScaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  key: const Key('wire-tap'),
                  onPressed: () => quranAudioOpenPlayerOnNotificationTap(
                    host,
                    Navigator.of(context, rootNavigator: true),
                  ),
                  child: const Text('wire'),
                ),
              ),
            ),
            bottomBar: const SizedBox(key: Key('nav'), height: 80),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(
      tester.element(find.byKey(const Key('wire-tap'))),
    );
  }

  testWidgets('a saved playlist in the mini and full player', (tester) async {
    final c = await pump(tester);
    final store = c.read(quranPlaylistStoreProvider);
    final p = await store.createPlaylist('ঘুমানোর আগে');
    await store.addAyah(p.id, const QuranRef(2, 255));
    await store.addSurah(p.id, 112);
    await store.addEntry(
      p.id,
      QuranPlaylistTarget.range(
        const QuranRange(QuranRef(2, 285), QuranRef(2, 286)),
      ),
    );
    final saved = (await store.getPlaylist(p.id))!;
    await c
        .read(quranPlaylistPlayerProvider)
        .play(saved, const QuranAudioLabels(bangla: true));
    await host.engine.play();
    await tester.pumpAndSettle();

    // The mini player now shows a playlist too.
    expect(find.byKey(const Key('quran-mini-player')), findsOneWidget);
    expect(find.text('ঘুমানোর আগে · অংশ ১/৩'), findsOneWidget);

    // A notification tap opens the full player, not the developer page.
    await tester.tap(find.byKey(const Key('wire-tap')));
    host.tap!();
    await tester.pumpAndSettle();
    expect(find.byType(QuranAudioPlayerScreen), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('audio-player-title'))).data,
      'ঘুমানোর আগে',
    );
    expect(find.text('অংশ ১/৩'), findsOneWidget);

    // Next item: Al-Ikhlas (its bismillah first).
    await tester.tap(find.byKey(const Key('audio-player-next-item')));
    await tester.pumpAndSettle();
    expect(host.current!.value.clip!.ref.surah, 112);
    expect(find.text('অংশ ২/৩'), findsOneWidget);
    await tester.tap(find.byKey(const Key('audio-player-previous-item')));
    await tester.pumpAndSettle();
    expect(host.current!.value.clip!.ref, const QuranRef(2, 255));

    // The items sheet: a tap plays from the third item.
    await tester.tap(find.byKey(const Key('audio-tool-ayahs')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('audio-items-list')), findsOneWidget);
    await tester.tap(find.byKey(const Key('audio-item-2')));
    await tester.pumpAndSettle();
    expect(host.current!.value.clip!.ref, const QuranRef(2, 285));

    // Download opens the playlist's own page.
    await tester.tap(find.byKey(const Key('audio-player-download')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('playlist-title')), findsOneWidget);
  });

  testWidgets('a collection played directly: no name, no download', (
    tester,
  ) async {
    final c = await pump(tester);
    final at = DateTime(2026, 12, 23);
    await c
        .read(quranPlaylistPlayerProvider)
        .play(
          QuranPlaylist(
            id: 'c1',
            name: 'আমার প্রিয়',
            entries: [
              QuranPlaylistEntry.ayah(
                id: 'e1',
                ayah: const QuranRef(2, 255),
                addedAt: at,
              ),
              QuranPlaylistEntry.ayah(
                id: 'e2',
                ayah: const QuranRef(13, 28),
                addedAt: at,
              ),
            ],
            createdAt: at,
            updatedAt: at,
          ),
          const QuranAudioLabels(bangla: true),
          source: QuranAudioQueueSource.collection,
        );
    await host.engine.play();
    await tester.pumpAndSettle();
    expect(find.text('একটি কালেকশন · অংশ ১/২'), findsOneWidget);
    await tester.tap(find.byKey(const Key('quran-mini-open')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('audio-player-title'))).data,
      'একটি কালেকশন',
    );
    expect(find.byKey(const Key('audio-player-download')), findsNothing);
  });

  testWidgets('a single range is shown as before', (tester) async {
    final c = await pump(tester);
    final controller = await host.obtain(const QuranAudioLabels(bangla: true));
    await controller.start(
      planQuranAudio(
        data: quran,
        start: const QuranRef(2, 30),
        end: const QuranRef(2, 32),
        reciterId: 'alafasy',
        quality: QuranAudioQuality.kbps64,
      ),
    );
    await host.engine.play();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('quran-mini-player')), findsOneWidget);
    await tester.tap(find.byKey(const Key('quran-mini-open')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('audio-player-title'))).data,
      'আল-বাকারা',
    );
    expect(find.byKey(const Key('audio-player-next-item')), findsNothing);
    expect(c.read(quranPlaylistStoreProvider), isNotNull);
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
