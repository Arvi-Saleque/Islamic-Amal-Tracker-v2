import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_write_identity.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_prefs.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_playlist_import.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_playlist_player.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_playlist_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio_playback.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_playlist.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_audio_ui_common.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_playlist_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_audio_mini_player.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'quran_audio_fakes.dart';

/// Phone test 1 (#320): a playlist set to start where it stopped, paused
/// part way, closed, and opened again.
void main() {
  late _MemorySettings settings;
  late FakeHost host;
  late FakeEngine engine;

  setUp(() {
    QuranAudioUi.fullPlayerOpen.value = 0;
    SharedPreferences.setMockInitialValues({});
    settings = _MemorySettings();
    engine = FakeEngine();
    host = FakeHost(engine);
  });

  Future<ProviderContainer> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2700);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(settings),
          quranDataProvider.overrideWith((ref) async => quran),
          quranAudioHostProvider.overrideWithValue(host),
          quranAccountKeyProvider.overrideWith((ref) => ref.watch(_key)),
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
                  key: const Key('home'),
                  onPressed: () {},
                  child: const Text('home'),
                ),
              ),
            ),
            bottomBar: const SizedBox(height: 80),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(
      tester.element(find.byKey(const Key('home'))),
    );
  }

  Future<QuranPlaylist> made(ProviderContainer c) async {
    final store = c.read(quranPlaylistStoreProvider);
    final p = await store.createPlaylist('ঘুমানোর আগে');
    await store.addSurah(p.id, 112);
    await store.addAyah(p.id, const QuranRef(2, 255));
    await store.addSurah(p.id, 113);
    await store.setListening(
      p.id,
      const QuranPlaylistListening(
        ayahPlays: 2,
        gap: QuranGapMode.s2,
        speed: 1.25,
        start: QuranPlaylistStart.lastPlace,
      ),
    );
    return (await store.getPlaylist(p.id))!;
  }

  Future<void> open(WidgetTester tester, QuranPlaylist p) async {
    unawaited(
      openQuranPlaylist(tester.element(find.byKey(const Key('home'))), p.id),
    );
    await tester.pumpAndSettle();
  }

  /// Plays it, moves to the second item, pauses there 6 seconds in, then
  /// closes the player from the mini player.
  Future<void> pauseAtSecondAndClose(
    WidgetTester tester,
    QuranPlaylist p,
  ) async {
    await open(tester, p);
    await tester.tap(find.byKey(const Key('playlist-play')));
    await tester.pumpAndSettle();
    await engine.play();
    await tester.pumpAndSettle();
    // Move on to the second item (2:255) by jumping there.
    final queue = host.current!.value.plan!.queue!;
    await host.current!.jumpTo(queue.entries[1].firstClip);
    await tester.pumpAndSettle();
    await engine.play();
    await tester.pumpAndSettle();
    engine.positions.add(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    // Back, pause, close, come back.
    Navigator.of(tester.element(find.byKey(const Key('playlist-title')))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quran-mini-play')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quran-mini-close')));
    await tester.pumpAndSettle();
  }

  testWidgets('paused, closed, opened again: go on from there', (tester) async {
    final c = await pump(tester);
    final p = await made(c);
    await pauseAtSecondAndClose(tester, p);
    // Stopping (the position back to 0) did not move the place.
    final point = await c
        .read(quranPlaylistPlayerProvider)
        .resumeStore!
        .pointOf(p.id, 'user:a');
    expect(point!.ayah, const QuranRef(2, 255));
    expect(point.position, const Duration(seconds: 6));
    await open(tester, p);
    expect(find.text('অংশ ২ থেকে চালিয়ে যান'), findsOneWidget);
    await tester.tap(find.byKey(const Key('playlist-play')));
    await tester.pumpAndSettle();
    expect(host.current!.value.clip!.ref, const QuranRef(2, 255));
    expect(engine.loads.last.pos, const Duration(seconds: 6));
  });

  testWidgets('"শুরু থেকে শুনুন" beside it starts from the first item', (
    tester,
  ) async {
    final c = await pump(tester);
    final p = await made(c);
    await pauseAtSecondAndClose(tester, p);
    await open(tester, p);
    expect(find.byKey(const Key('playlist-play-start')), findsOneWidget);
    await tester.tap(find.byKey(const Key('playlist-play-start')));
    await tester.pumpAndSettle();
    expect(host.current!.value.clip!.ref.surah, 112);
    expect(engine.loads.last.pos, Duration.zero);
    // Playing now: only the one button.
    expect(find.byKey(const Key('playlist-play-start')), findsNothing);
  });

  testWidgets('while the app is still signing in, the place is there', (
    tester,
  ) async {
    final c = await pump(tester);
    final p = await made(c);
    await pauseAtSecondAndClose(tester, p);

    // A cold start: no account yet when the page opens.
    c.read(_key.notifier).set(null);
    await open(tester, p);
    expect(find.text('অংশ ২ থেকে চালিয়ে যান'), findsOneWidget);
    await tester.tap(find.byKey(const Key('playlist-play')));
    await tester.pumpAndSettle();
    expect(host.current!.value.clip!.ref, const QuranRef(2, 255));

    // Signed in meanwhile: it is still found, and saved for the account.
    c.read(_key.notifier).set('user:a');
    await tester.pumpAndSettle();
    expect(
      (await c
              .read(quranPlaylistPlayerProvider)
              .resumeStore!
              .pointOf(p.id, 'user:a'))
          ?.ayah,
      const QuranRef(2, 255),
    );
  });
}

final _key = NotifierProvider<_Key, String?>(_Key.new);

class _Key extends Notifier<String?> {
  @override
  String? build() => 'user:a';

  void set(String? value) => state = value;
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
