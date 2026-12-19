import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_translation_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_word_meanings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_display.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_word_meanings.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_reader_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';

import 'quran_fixture.dart';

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
  group('QUL Bangla word meanings', () {
    final data = buildQuranData((
      text: File(quranTextAsset).readAsStringSync(),
      metadata: File(quranMetadataAsset).readAsStringSync(),
    ));
    final meanings = parseQuranWordMeanings(
      File(quranWordMeaningsAsset).readAsStringSync(),
    );

    test('every ayah has one place for each of its words', () {
      for (var i = 0; i < data.ayahCount; i++) {
        final body = ayahDisplayParts(data, i).body;
        final words = quranAyahWords(body, null);
        expect(
          meanings.at(i),
          hasLength(words.length),
          reason: '${data.refAt(i)}',
        );
      }
    });

    test('meanings land on the right words', () {
      String meaningOf(QuranRef ref, int word) {
        final i = data.indexOf(ref);
        return quranAyahWords(
          ayahDisplayParts(data, i).body,
          meanings.at(i),
        )[word].meaning!;
      }

      expect(meaningOf(const QuranRef(1, 2), 0), 'সকল প্রশংসা');
      expect(meaningOf(const QuranRef(114, 6), 0), isNotEmpty);
      // 95:1 starts after its bismillah.
      expect(meaningOf(const QuranRef(95, 1), 0), 'শপথ তীন (ডুমুর)');
    });

    test('almost every word has a meaning', () {
      var missing = 0;
      for (final ayah in meanings.ayahs) {
        missing += ayah.where((m) => m == null).length;
      }
      expect(missing, lessThan(20));
    });
  });

  test('a pause mark stays with the word before it', () {
    final words = quranAyahWords('أ ب ۚ ج', ['এক', 'দুই', 'তিন']);
    expect(words.map((w) => w.arabic), ['أ', 'ب ۚ', 'ج']);
    expect(words.map((w) => w.meaning), ['এক', 'দুই', 'তিন']);
  });

  test('word-by-word is off until turned on, and remembered', () {
    expect(const QuranReaderPrefs().wordByWord, isFalse);
    final on = const QuranReaderPrefs().copyWith(wordByWord: true);
    expect(on.toJson()['word_by_word'], isTrue);
    expect(
      QuranReaderPrefs.fromJson('{"word_by_word":true}').wordByWord,
      isTrue,
    );
  });

  testWidgets('word-by-word mode shows each word\'s meaning', (tester) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final data = fixtureQuran();
    final fake = QuranWordMeanings([
      for (var i = 0; i < data.ayahCount; i++)
        [
          for (final _ in quranAyahWords(ayahDisplayParts(data, i).body, null))
            'মানে$i',
        ],
    ]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          quranDataProvider.overrideWith((ref) async => data),
          quranReaderStoreProvider.overrideWithValue(_NoSaveStore()),
          quranReaderPrefsProvider.overrideWith(
            (ref) => Stream.value(
              const QuranReaderPrefs(keepScreenOn: false, wordByWord: true),
            ),
          ),
          quranBookmarksProvider.overrideWith(
            (ref) => Stream.value(const <QuranBookmark>[]),
          ),
          arabicFontSettingsProvider.overrideWith(
            (ref) => Stream.value(ArabicFontSettings.defaults),
          ),
          quranShownTranslationsProvider.overrideWithValue(const []),
          quranWordMeaningsProvider.overrideWith((ref) async => fake),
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
    expect(find.text('মানে$index'), findsWidgets);

    // The tapped ayah's word button opens the meanings sheet.
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));
    await tester.tap(find.text('মানে$index').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(bn.quranWordMeanings));
    await tester.pumpAndSettle();
    expect(find.text(bn.quranWordMeaningsSource), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });
}
