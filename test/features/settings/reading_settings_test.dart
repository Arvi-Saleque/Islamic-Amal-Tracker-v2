import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_bn.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_text_scaler.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/dua/presentation/widgets/quran_arabic_text.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/presentation/widgets/arabic_font_settings_card.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/presentation/widgets/reading_settings_cards.dart';

/// "লেখা ও পড়া": saved values, easy reading mode, the app text size.
void main() {
  group('Arabic samples', () {
    test('are the dua book\'s own text of Quran 1:1 and 1:2', () {
      final seed = File(
        'lib/src/core/database/seeds/dua_entry_seed.dart',
      ).readAsStringSync();
      for (final sample in [
        arabicSampleBismillahUthmani,
        arabicSampleBismillahIndoPak,
        arabicSampleHamdUthmani,
        arabicSampleHamdIndoPak,
      ]) {
        expect(seed, contains(sample));
      }
    });

    test('preview uses the dua pages\' text and font', () {
      const indoPak = ArabicFontSettings.defaults;
      expect(arabicPreviewFor(indoPak), (
        text: arabicSampleWithoutAyahEnd(arabicSampleHamdIndoPak),
        fontMode: ArabicFontMode.noorehuda,
      ));
      // No ayah-end sign left alone at the end (phone check 2026-11-21).
      final trimmed = arabicSampleWithoutAyahEnd(arabicSampleHamdIndoPak);
      expect(trimmed.runes.any((r) => r >= 0xE000 && r <= 0xF8FF), isFalse);
      expect(trimmed.runes.any((r) => r >= 0x06D6 && r <= 0x06ED), isFalse);
      expect(arabicSampleHamdIndoPak, startsWith(trimmed));
      final hafs = indoPak.copyWith(
        scriptMode: ArabicScriptMode.uthmani,
        fontMode: ArabicFontMode.notoNaskh,
      );
      expect(arabicPreviewFor(hafs), (
        text: arabicSampleWithoutAyahEnd(arabicSampleHamdUthmani),
        fontMode: ArabicFontMode.notoNaskh,
      ));
      final mushafFont = hafs.copyWith(fontMode: ArabicFontMode.noorehuda);
      expect(
        arabicPreviewFor(mushafFont).fontMode,
        ArabicFontMode.noorehudaText,
      );
    });

    test('font samples: IndoPak text only for the IndoPak font', () {
      expect(
        arabicFontSample(ArabicFontMode.noorehuda),
        arabicSampleWithoutAyahEnd(arabicSampleBismillahIndoPak),
      );
      for (final mode in ArabicFontMode.values) {
        if (mode == ArabicFontMode.noorehuda) continue;
        expect(arabicFontSample(mode), arabicSampleBismillahUthmani);
      }
    });
  });

  group('saved values', () {
    test('nothing saved: IndoPak script, Noorehuda font', () {
      final settings = arabicFontSettingsFromMap(const {});
      expect(settings, ArabicFontSettings.defaults);
      expect(settings.scriptMode, ArabicScriptMode.indopak);
      expect(settings.fontMode, ArabicFontMode.noorehudaText);
    });

    test(
      'a saved "noorehuda" (it meant IndoPak) reads as the Noorehuda font',
      () {
        final settings = arabicFontSettingsFromMap(const {
          'arabic_font.script_mode': 'indopak',
          'arabic_font.font_mode': 'noorehuda',
          'arabic_font.size': '30.0',
        });
        expect(settings.scriptMode, ArabicScriptMode.indopak);
        expect(settings.fontMode, ArabicFontMode.noorehudaText);
        expect(settings.fontSize, 30);
      },
    );

    test('a user who chose Uthmani + Hafs keeps it', () {
      final settings = arabicFontSettingsFromMap(const {
        'arabic_font.script_mode': 'uthmani',
        'arabic_font.font_mode': 'notoNaskh',
      });
      expect(settings.scriptMode, ArabicScriptMode.uthmani);
      expect(settings.fontMode, ArabicFontMode.notoNaskh);
    });

    test('the oldest format still reads', () {
      final settings = arabicFontSettingsFromMap(const {
        'arabic_font.family': 'AmiriQuran',
      });
      expect(settings.scriptMode, ArabicScriptMode.uthmani);
      expect(settings.fontMode, ArabicFontMode.amiriQuran);
    });

    test('sizes stay within bounds, new fields read', () {
      final settings = arabicFontSettingsFromMap(const {
        'arabic_font.size': '99',
        'reading.bangla_size': '5',
        'arabic_font.bold': 'true',
        'reading.line_spacing': 'wide',
        'reading.easy_mode': 'true',
      });
      expect(settings.fontSize, ArabicFontSettings.maxFontSize);
      expect(settings.banglaSize, ArabicFontSettings.minBanglaSize);
      expect(settings.bold, isTrue);
      expect(settings.lineSpacing, ReadingLineSpacing.wide);
      expect(settings.easyMode, isTrue);
    });
  });

  test('the app text size follows the phone unless turned off', () {
    expect(const AppTextSettings().factor, 1);
    expect(
      const AppTextSettings(scale: AppTextScale.extraLarge).factor,
      1,
      reason: 'following the phone ignores the saved size',
    );
    expect(
      const AppTextSettings(
        followPhone: false,
        scale: AppTextScale.extraLarge,
      ).factor,
      1.3,
    );
  });

  test('pronunciation shows unless turned off', () {
    expect(arabicFontSettingsFromMap(const {}).showTransliteration, isTrue);
    expect(
      arabicFontSettingsFromMap(const {
        'reading.show_transliteration': 'false',
      }).showTransliteration,
      isFalse,
    );
  });

  group('easy reading mode', () {
    test('raises to its minimums and keeps bigger values', () {
      final off = ArabicFontSettings.defaults;
      expect(off.effective, off);

      final on = off.copyWith(easyMode: true).effective;
      expect(on.fontSize, ArabicFontSettings.easyFontSize);
      expect(on.banglaSize, ArabicFontSettings.easyBanglaSize);
      expect(on.bold, isTrue);
      expect(on.lineSpacing, ReadingLineSpacing.wide);
      expect(on.fontMode, off.fontMode, reason: 'the chosen font stays');

      final big = off
          .copyWith(easyMode: true, fontSize: 50, banglaSize: 24)
          .effective;
      expect(big.fontSize, 50);
      expect(big.banglaSize, 24);
    });
  });

  group('app text size', () {
    test('normal keeps the phone scaler; others multiply it, capped', () {
      const phone = TextScaler.linear(1.2);
      expect(identical(appTextScaler(phone, 1), phone), isTrue);
      expect(appTextScaler(const TextScaler.linear(1), 1.3).scale(10), 13);
      expect(
        appTextScaler(const TextScaler.linear(2), 1.3).scale(10),
        closeTo(10 * maxAppTextScale, 1e-9),
      );
    });
  });

  test('Noorehuda gets a plain alef for the alef wasla, others not', () {
    const text = 'ٱلْحَمْدُ';
    expect(QuranArabicText.displayTextFor(text, 'Noorehuda'), 'الْحَمْدُ');
    expect(QuranArabicText.displayTextFor(text, 'Hafs'), text);
  });

  Widget page({double textScale = 1}) => ProviderScope(
    overrides: [
      arabicFontSettingsProvider.overrideWith(
        (ref) => Stream.value(ArabicFontSettings.defaults),
      ),
      appTextSettingsProvider.overrideWith(
        (ref) => Stream.value(const AppTextSettings()),
      ),
    ],
    child: MaterialApp(
      locale: const Locale('bn'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.fromPreset(AppThemePreset.iamLight),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            AppTextSizeCard(),
            ArabicFontSettingsCard(),
            BanglaReadingCard(),
            EasyReadingCard(),
          ],
        ),
      ),
    ),
  );

  testWidgets('the reading page lists the fonts and passes tap targets', (
    tester,
  ) async {
    final l10n = AppLocalizationsBn();
    // Tall enough that every card of the lazy list is built.
    tester.view.physicalSize = const Size(400 * 3, 2400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();

    expect(find.text(l10n.readingAppTextSizeTitle), findsOneWidget);
    expect(find.text(l10n.textSizeFollowPhone), findsOneWidget);
    expect(find.text(l10n.showTransliterationTitle), findsOneWidget);
    expect(find.text(l10n.easyReadingTitle), findsOneWidget);
    // Defaults are IndoPak: the font row says ayahs keep the IndoPak font.
    expect(find.text(l10n.indopakFontSettingsNote), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    // The font line opens the picker with every font and a sample.
    await tester.tap(find.text(l10n.arabicFontTitle));
    await tester.pumpAndSettle();
    // Look inside the sheet only: the page row shows the chosen font too.
    Finder inSheet(Finder finder) =>
        find.descendant(of: find.byType(BottomSheet), matching: finder);
    for (final mode in arabicFontChoices) {
      final label = inSheet(find.text(arabicFontLabel(l10n, mode)));
      await tester.scrollUntilVisible(
        label,
        200,
        scrollable: inSheet(find.byType(Scrollable)).first,
      );
      expect(label, findsOneWidget);
    }
    handle.dispose();
  });

  testWidgets('the reading page fits at twice the text size', (tester) async {
    tester.view.physicalSize = const Size(360 * 3, 800 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(page(textScale: 2));
    await tester.pumpAndSettle();
    for (var i = 0; i < 12; i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -400));
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  });
}
