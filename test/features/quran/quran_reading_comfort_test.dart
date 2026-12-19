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
    test('focus tint and screen-on are on unless turned off', () {
      const prefs = QuranReaderPrefs();
      expect(prefs.focusLine, isTrue);
      expect(prefs.keepScreenOn, isTrue);
      expect(prefs.toJson().containsKey('focus_line'), isFalse);

      final off = prefs.copyWith(focusLine: false, keepScreenOn: false);
      final back = QuranReaderPrefs.fromJson(_json(off.toJson()));
      expect(back.focusLine, isFalse);
      expect(back.keepScreenOn, isFalse);
      expect(QuranReaderPrefs.fromJson('{"font":"kitab"}').focusLine, isTrue);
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
      find.text(bn.quranShareTranslator(quranTranslationBnZakaria.nameBn)),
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
