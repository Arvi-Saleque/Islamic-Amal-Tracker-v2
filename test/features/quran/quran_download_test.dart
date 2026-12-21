import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_download_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_download.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_translation.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_acknowledgements_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_downloads_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_tafsir_view.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';

import 'quran_fixture.dart';

class _FakeStore implements QuranDownloadStore {
  _FakeStore({this.downloaded = const {}});

  final Set<String> downloaded;

  @override
  Future<bool> has(QuranDownloadItem item) async =>
      downloaded.contains(item.id);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('Mukhtasar comes from QuranEnc as a tafsir', () {
    expect(quranDownloads, contains(quranDownloadMukhtasarBn));
    expect(quranDownloadMukhtasarBn.kind, QuranDownloadKind.tafsir);
    expect(quranDownloadMukhtasarBn.sha256, hasLength(64));
    expect(
      QuranDownloadItem.byId('bengali_mokhtasar'),
      quranDownloadMukhtasarBn,
    );
  });

  Widget app(List overrides, Widget home) => ProviderScope(
    overrides: [
      arabicFontSettingsProvider.overrideWith(
        (ref) => Stream.value(ArabicFontSettings.defaults),
      ),
      quranDataProvider.overrideWith((ref) async => fixtureQuran()),
      quranReaderPrefsProvider.overrideWith(
        (ref) => Stream.value(const QuranReaderPrefs()),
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

  Widget opener() => Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () =>
              showQuranTafsir(context: context, index: 7, title: '২:১'),
          child: const Text('open'),
        ),
      ),
    ),
  );

  testWidgets('downloads page offers every tafsir', (tester) async {
    tester.view.physicalSize = const Size(390, 1600) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));
    await tester.pumpWidget(
      app([
        quranDownloadStoreProvider.overrideWithValue(_FakeStore()),
      ], const QuranDownloadsScreen()),
    );
    await tester.pumpAndSettle();
    expect(find.text(quranDownloadMukhtasarBn.nameBn), findsOneWidget);
    for (final item in quranDownloads) {
      expect(find.text(item.nameBn), findsOneWidget);
    }
    expect(find.text(bn.quranDownload), findsNWidgets(quranDownloads.length));
    expect(tester.takeException(), isNull);
  });

  testWidgets('tafsir sheet with none downloaded offers to download one', (
    tester,
  ) async {
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));
    await tester.pumpWidget(
      app([
        quranDownloadStoreProvider.overrideWithValue(_FakeStore()),
      ], opener()),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    // No tafsir yet: the sheet opens at the list, every tafsir with its
    // size and a download button.
    expect(find.text(bn.quranTafsirPick), findsOneWidget);
    expect(find.text(bn.quranTafsirDownloadedSection), findsOneWidget);
    expect(find.text(bn.quranTafsirDownloadSection), findsOneWidget);
    for (final item in quranTafsirItems) {
      expect(find.text(item.nameBn), findsOneWidget);
    }
    expect(
      find.byIcon(Icons.download_rounded),
      findsNWidgets(quranTafsirItems.length),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('tafsir sheet shows the downloaded tafsir of the ayah', (
    tester,
  ) async {
    final texts = [for (var i = 0; i < 10; i++) 'তাফসীর $i'];
    await tester.pumpWidget(
      app([
        quranDownloadStoreProvider.overrideWithValue(
          _FakeStore(downloaded: {quranDownloadMukhtasarBn.id}),
        ),
        quranDownloadedTextProvider(quranDownloadMukhtasarBn.id).overrideWith(
          (ref) async => QuranTranslation(
            info: quranDownloadMukhtasarBn.info,
            texts: texts,
            notice: '',
          ),
        ),
      ], opener()),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('তাফসীর 7'), findsOneWidget);
    expect(find.textContaining('একসাথে'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a group of ayahs says which ayahs it explains', (tester) async {
    final data = fixtureQuran();
    final texts = [for (var i = 0; i < data.ayahCount; i++) 'একসাথের লেখা'];
    await tester.pumpWidget(
      app([
        quranDownloadStoreProvider.overrideWithValue(
          _FakeStore(downloaded: {quranDownloadIbnKathirBn.id}),
        ),
        quranDownloadedTextProvider(quranDownloadIbnKathirBn.id).overrideWith(
          (ref) async => QuranTranslation(
            info: quranDownloadIbnKathirBn.info,
            texts: texts,
            notice: '',
            groupStarts: [
              for (var i = 0; i < data.ayahCount; i++) i >= 7 ? 7 : i,
            ],
          ),
        ),
      ], opener()),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('একসাথের লেখা'), findsOneWidget);
    expect(find.textContaining('একসাথে'), findsWidgets);
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));
    expect(
      find.text(
        bn.quranTafsirGroup(
          '${data.refAt(7).ayah}'.toBnDigits(),
          '${data.refAt(8).ayah}'.toBnDigits(),
        ),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the credits name every downloadable tafsir', (tester) async {
    tester.view.physicalSize = const Size(390, 6000) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));
    await tester.pumpWidget(app([], const QuranAcknowledgementsScreen()));
    await tester.pumpAndSettle();
    for (final line in [
      bn.quranAckTafsirIbnKathir,
      bn.quranAckTafsirAhsanulBayaan,
      bn.quranAckTafsirZakaria,
      bn.quranAckTafsirMukhtasar,
      bn.quranAckTranslationSaheeh,
      bn.quranAckTranslationMoreBn,
    ]) {
      expect(find.text(line), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
}

extension on String {
  String toBnDigits() =>
      replaceAllMapped(RegExp('[0-9]'), (m) => '০১২৩৪৫৬৭৮৯'[int.parse(m[0]!)]);
}
