import 'dart:convert';

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_translation.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_reading_time.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_share_image.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_ayah_view.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_keep_awake.dart';

import 'quran_fixture.dart';

void main() {
  group('reading time', () {
    test('words are counted by spaces, lone stop marks are not words', () {
      expect(
        quranWordCount('ذَٰلِكَ ٱلْكِتَـٰبُ لَا رَيْبَ ۛ فِيهِ ۛ هُدًى'),
        6,
      );
      expect(quranWordCount(fixtureBismillah), 4);
    });

    test('minutes are at least 1 and follow the word count', () {
      final data = fixtureQuran();
      expect(quranMinutesBetween(data, 0, 2), 1);
      expect(
        quranWordsBetween(data, 0, 2),
        quranWordCount(data.textAt(0)) +
            quranWordCount(data.textAt(1)) +
            quranWordCount(data.textAt(2)),
      );
      expect(quranWordsBetween(data, 3, 2), 0);
    });

    test('section ends: the surah and the juz that hold an ayah', () {
      final data = fixtureQuran();
      // Fixture: juz 2 starts at 2:3 (index 5); surah 2 is indexes 3-6.
      expect(quranSectionEnds(data, 3), (surahEnd: 6, juzEnd: 4));
      expect(quranSectionEnds(data, 5), (surahEnd: 6, juzEnd: 8));
    });

    test('the whole Quran takes about 20 hours at this pace', () {
      final quran = buildQuranData((
        text: File(quranTextAsset).readAsStringSync(),
        metadata: File(quranMetadataAsset).readAsStringSync(),
      ));
      final words = quranWordsBetween(quran, 0, quran.ayahCount - 1);
      expect(words, inInclusiveRange(77000, 79000));
      final hours = quranMinutesBetween(quran, 0, quran.ayahCount - 1) / 60;
      expect(hours, inInclusiveRange(18, 22));
      // Al-Fatihah: 29 words, about a minute.
      expect(quranWordsBetween(quran, 0, 6), 29);
      expect(quranMinutesBetween(quran, 0, 6), 1);
    });
  });

  group('reader prefs', () {
    test('focus tint is off and screen-on is on unless changed', () {
      const prefs = QuranReaderPrefs();
      expect(prefs.focusLine, isFalse);
      expect(prefs.keepScreenOn, isTrue);
      expect(prefs.toJson().containsKey('focus_line'), isFalse);

      final changed = prefs.copyWith(focusLine: true, keepScreenOn: false);
      final back = QuranReaderPrefs.fromJson(_json(changed.toJson()));
      expect(back.focusLine, isTrue);
      expect(back.keepScreenOn, isFalse);
      expect(QuranReaderPrefs.fromJson('{"font":"kitab"}').focusLine, isFalse);
      // Turned off before Step 04: stays off.
      expect(
        QuranReaderPrefs.fromJson('{"focus_line":false}').focusLine,
        isFalse,
      );
    });

    test('reader text sizes, order and tafsir are kept', () {
      const prefs = QuranReaderPrefs(
        translationIds: ['bn.bengali', 'bengali_zakaria'],
      );
      // Before the reader sets an order, the settings list's order.
      expect(prefs.shownTranslationIds, ['bengali_zakaria', 'bn.bengali']);
      final ordered = prefs
          .withPrimaryTranslation('bn.bengali')
          .copyWith(
            translationSize: 20,
            lineHeight: 2.4,
            tafsirId: 'bengali_mokhtasar',
            tafsirSize: 18,
            tafsirLineHeight: 1.8,
          );
      final back = QuranReaderPrefs.fromJson(jsonEncode(ordered.toJson()));
      expect(back.shownTranslationIds, ['bn.bengali', 'bengali_zakaria']);
      expect(back.translationSize, 20);
      expect(back.lineHeight, 2.4);
      expect(back.tafsirId, 'bengali_mokhtasar');
      expect(back.tafsirSize, 18);
      expect(back.tafsirLineHeight, 1.8);

      final off = back.copyWith(translationsOff: true);
      expect(off.shownTranslationIds, isEmpty);
      expect(off.pickedTranslationIds, ['bn.bengali', 'bengali_zakaria']);
      final reset = back.without(const ['tafsir_size', 'tafsir_line_height']);
      expect(reset.tafsirSize, isNull);
      expect(reset.tafsirId, 'bengali_mokhtasar');
    });
  });

  testWidgets('the screen stays on until the last reading page is gone', (
    tester,
  ) async {
    Widget app(Widget child) => ProviderScope(
      overrides: [
        quranReaderPrefsProvider.overrideWith(
          (ref) => Stream.value(const QuranReaderPrefs()),
        ),
      ],
      child: MaterialApp(home: child),
    );
    await tester.pumpWidget(
      app(const QuranKeepAwake(child: QuranKeepAwake(child: SizedBox()))),
    );
    await tester.pump();
    expect(QuranKeepAwake.holders, 2);
    await tester.pumpWidget(app(const QuranKeepAwake(child: SizedBox())));
    await tester.pump();
    expect(QuranKeepAwake.holders, 1);
    await tester.pumpWidget(app(const SizedBox()));
    expect(QuranKeepAwake.holders, 0);
  });

  testWidgets('the picture card can carry a translation and its name', (
    tester,
  ) async {
    final data = fixtureQuran();
    final translation = QuranTranslation(
      info: quranTranslationBnZakaria,
      texts: [for (var i = 0; i < data.ayahCount; i++) 'অনুবাদ $i'],
      notice: '',
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('bn'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.fromPreset(AppThemePreset.iamLight),
        home: Scaffold(
          body: SingleChildScrollView(
            child: QuranAyahImageCard(
              data: data,
              ayah: const QuranRef(2, 1),
              look: QuranTextLook(
                font: const QuranReaderPrefs().effectiveFont,
                fontSize: 28,
                lineHeight: 2,
              ),
              translation: translation,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));
    final index = data.indexOf(const QuranRef(2, 1));
    expect(find.text('অনুবাদ $index', findRichText: true), findsOneWidget);
    expect(
      find.text(
        bn.quranShareTranslator(
          '${quranTranslationBnZakaria.nameBn} · '
          '${bn.quranSourceVersion('১.১.১')} · ${bn.quranSourceQuranEnc}',
        ),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the picture card shows the ayah without the bismillah', (
    tester,
  ) async {
    final data = fixtureQuran();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('bn'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.fromPreset(AppThemePreset.iamLight),
        home: Scaffold(
          body: QuranAyahImageCard(
            data: data,
            ayah: const QuranRef(2, 1),
            look: QuranTextLook(
              font: const QuranReaderPrefs().effectiveFont,
              fontSize: 28,
              lineHeight: 2,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final bn = await AppLocalizations.delegate.load(const Locale('bn'));
    expect(find.byType(QuranAyahText), findsOneWidget);
    expect(find.text(bn.quranShareFooter(bn.appTitle)), findsOneWidget);
    final text = tester.widget<QuranAyahText>(find.byType(QuranAyahText));
    expect(text.text, 'الٓمٓ');
    expect(tester.takeException(), isNull);
  });
}

String _json(Map<String, Object?> map) =>
    '{${map.entries.map((e) => '"${e.key}":${e.value}').join(',')}}';
