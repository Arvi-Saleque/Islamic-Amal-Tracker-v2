import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_prefs.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_audio_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_translation_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_audio.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_audio_entry.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_audio_player_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_reader_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_bookmark_list.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'quran_audio_fakes.dart';

/// Ways into the audio from reading (audio UI Scene 01): the surah reader,
/// an ayah's menu and the bookmarks, all on the one shared player.

class _NoSaveStore implements QuranReaderStore {
  @override
  Future<void> savePrefs(QuranReaderPrefs prefs) async {}

  @override
  Future<void> saveLastRead(
    QuranRef ref, {
    required int page,
    DateTime? now,
  }) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FakeEngine engine;
  late FakeHost host;

  setUp(() {
    engine = FakeEngine();
    host = FakeHost(engine);
  });

  Widget app(
    Widget home, {
    List<QuranBookmark> bookmarks = const [],
    AppThemePreset theme = AppThemePreset.iamLight,
  }) => ProviderScope(
    overrides: [
      quranDataProvider.overrideWith((ref) async => quran),
      quranAudioHostProvider.overrideWithValue(host),
      noAudioFiles,
      quranAudioDownloadedProvider.overrideWith(
        (ref) async => const QuranAudioDownloaded(),
      ),
      quranReaderStoreProvider.overrideWithValue(_NoSaveStore()),
      quranReaderPrefsProvider.overrideWith(
        (ref) => Stream.value(const QuranReaderPrefs(keepScreenOn: false)),
      ),
      arabicFontSettingsProvider.overrideWith(
        (ref) => Stream.value(ArabicFontSettings.defaults),
      ),
      quranBookmarksProvider.overrideWith((ref) => Stream.value(bookmarks)),
      quranShownTranslationsProvider.overrideWithValue(const []),
    ],
    child: MaterialApp(
      locale: const Locale('bn'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.fromPreset(theme),
      home: home,
    ),
  );

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  Widget button(Future<bool> Function(BuildContext) onTap) => Scaffold(
    body: Builder(
      builder: (context) => Center(
        child: TextButton(
          key: const Key('go'),
          onPressed: () => onTap(context),
          child: const Text('go'),
        ),
      ),
    ),
  );

  testWidgets('from an ayah: to the surah end, from that ayah, '
      'saved reciter', (tester) async {
    phone(tester);
    SharedPreferences.setMockInitialValues({});
    await QuranAudioChoiceStore().save(
      const QuranAudioChoice(
        reciterId: 'husary',
        quality: QuranAudioQuality.kbps64,
      ),
    );
    await tester.pumpWidget(
      app(button((c) => listenQuranFrom(c, const QuranRef(2, 255)))),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('go')));
    await tester.pumpAndSettle();
    final s = host.current!.value;
    expect(s.plan!.range, const QuranRange(QuranRef(2, 255), QuranRef(2, 286)));
    expect(s.plan!.reciterId, 'husary');
    expect(s.clip!.ref, const QuranRef(2, 255));
    expect(find.byType(QuranAudioPlayerScreen), findsOneWidget);
  });

  testWidgets('a range from ayah 1 keeps its bismillah', (tester) async {
    phone(tester);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      app(
        button(
          (c) => listenQuranRange(
            c,
            range: const QuranRange(QuranRef(18, 1), QuranRef(18, 10)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('go')));
    await tester.pumpAndSettle();
    final s = host.current!.value;
    expect(s.index, 0);
    expect(s.clip!.isBismillah, isTrue);
  });

  testWidgets('a bookmark plays just its ayah', (tester) async {
    phone(tester);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      app(
        Scaffold(body: QuranBookmarkList(onOpen: (QuranRef _) {})),
        bookmarks: [
          QuranBookmark(
            id: 'b1',
            ref: const QuranRef(2, 30),
            createdAt: DateTime(2026, 12, 22),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('আয়াতটি শুনুন'));
    await tester.pumpAndSettle();
    expect(
      host.current!.value.plan!.range,
      const QuranRange(QuranRef(2, 30), QuranRef(2, 30)),
    );
  });

  for (final theme in [AppThemePreset.iamLight, AppThemePreset.iamDark]) {
    testWidgets('the reader menu plays the surah on screen (${theme.name})', (
      tester,
    ) async {
      phone(tester);
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        app(const QuranReaderScreen(start: QuranRef(36, 1)), theme: theme),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('এই সূরা শুনুন'));
      await tester.pumpAndSettle();
      final p = host.current!.value.plan!;
      expect(p.range!.start, const QuranRef(36, 1));
      expect(p.range!.end, QuranRef(36, quran.surah(36).ayahCount));
      expect(find.byType(QuranAudioPlayerScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 4));
    });
  }
}
