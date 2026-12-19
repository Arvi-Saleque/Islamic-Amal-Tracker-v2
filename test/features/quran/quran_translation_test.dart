import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_text_parser.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_translation_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_translation.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_reader_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';

import 'quran_fixture.dart';

/// sha256 of Tanzil's bn.bengali (Muhiuddin Khan, last update 30 April
/// 2011) as downloaded. Never edit the file (Tanzil's terms); for a new
/// version replace it whole and update this hash.
const _khanSha256 =
    '175697eaa9b0106bb96ecb388ff145f02a9bceb82e70e2ec879cc227b8bc0a1a';

class _NoSaveStore implements QuranReaderStore {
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
  group('Muhiuddin Khan (Tanzil bn.bengali)', () {
    final file = File(quranTranslationBnKhan.asset);
    final order = parseTanzilText(File(quranTextAsset).readAsStringSync()).refs;

    test('the file is Tanzil\'s, as downloaded', () {
      expect(sha256.convert(file.readAsBytesSync()).toString(), _khanSha256);
    });

    test('has every ayah in the Quran text\'s order, and its notice', () {
      final t = parseQuranTranslation(
        quranTranslationBnKhan,
        file.readAsStringSync(),
        order,
      );
      expect(t.texts, hasLength(6236));
      expect(t.texts.every((s) => s.trim().isNotEmpty), isTrue);
      expect(t.textAt(0), startsWith('শুরু করছি আল্লাহর নামে'));
      expect(t.notice, contains('Muhiuddin Khan'));
      expect(t.notice, contains('Tanzil'));
    });

    test('a file missing an ayah is refused', () {
      final lines = file.readAsStringSync().split('\n')..removeAt(10);
      expect(
        () => parseQuranTranslation(
          quranTranslationBnKhan,
          lines.join('\n'),
          order,
        ),
        throwsFormatException,
      );
    });
  });

  group('reader settings', () {
    test('never picked: the first translation shows', () {
      expect(const QuranReaderPrefs().shownTranslationIds, [
        quranTranslations.first.id,
      ]);
    });

    test('turned off: Arabic only, and it is remembered', () {
      final off = const QuranReaderPrefs().withTranslation(
        quranTranslationBnKhan.id,
        shown: false,
      );
      expect(off.shownTranslationIds, isEmpty);
      final back = QuranReaderPrefs.fromJson(
        '{"translations":[],"font_size":30}',
      );
      expect(back.translationIds, isEmpty);
      expect(back.shownTranslationIds, isEmpty);
      expect(off.toJson()['translations'], isEmpty);
    });

    test('unknown ids are ignored; old settings keep the default', () {
      final prefs = QuranReaderPrefs.fromJson(
        '{"translations":["gone","bn.bengali"]}',
      );
      expect(prefs.shownTranslationIds, ['bn.bengali']);
      expect(
        QuranReaderPrefs.fromJson('{"font":"hafs"}').translationIds,
        isNull,
      );
      expect(
        const QuranReaderPrefs().toJson().containsKey('translations'),
        isFalse,
      );
    });
  });

  testWidgets('the reader shows the translation under each ayah', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final data = fixtureQuran();
    final translation = QuranTranslation(
      info: quranTranslationBnKhan,
      texts: [for (var i = 0; i < data.ayahCount; i++) 'অনুবাদ ${i + 1}'],
      notice: '',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          quranDataProvider.overrideWith((ref) async => data),
          quranReaderStoreProvider.overrideWithValue(_NoSaveStore()),
          quranReaderPrefsProvider.overrideWith(
            (ref) => Stream.value(const QuranReaderPrefs(keepScreenOn: false)),
          ),
          quranBookmarksProvider.overrideWith(
            (ref) => Stream.value(const <QuranBookmark>[]),
          ),
          arabicFontSettingsProvider.overrideWith(
            (ref) => Stream.value(ArabicFontSettings.defaults),
          ),
          quranShownTranslationsProvider.overrideWithValue([translation]),
        ],
        child: MaterialApp(
          locale: const Locale('bn'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.fromPreset(AppThemePreset.iamLight),
          home: const QuranReaderScreen(start: QuranRef(2, 1)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final index = data.indexOf(const QuranRef(2, 1));
    expect(find.text('অনুবাদ ${index + 1}'), findsOneWidget);
    // One translation: no translator's name above it.
    expect(find.text(quranTranslationBnKhan.nameBn), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });
}
