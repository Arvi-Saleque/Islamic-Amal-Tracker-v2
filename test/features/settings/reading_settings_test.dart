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
        arabicSampleHamdUthmani,
      ]) {
        expect(seed, contains(sample));
      }
    });

    test('preview: Quran 1:2 in the chosen font', () {
      const defaults = ArabicFontSettings.defaults;
      expect(arabicPreviewFor(defaults), (
        text: arabicSampleWithoutAyahEnd(arabicSampleHamdUthmani),
        fontMode: ArabicFontMode.noorehudaText,
      ));
      final hafs = defaults.copyWith(fontMode: ArabicFontMode.notoNaskh);
      expect(arabicPreviewFor(hafs).fontMode, ArabicFontMode.notoNaskh);
      // The removed IndoPak font's legacy name reads as Noorehuda.
      final legacy = defaults.copyWith(fontMode: ArabicFontMode.noorehuda);
      expect(arabicPreviewFor(legacy).fontMode, ArabicFontMode.noorehudaText);
    });

    test('ayah-end signs are dropped from a sample', () {
      expect(
        arabicSampleWithoutAyahEnd('\u0631\u0628 \u06D9\uF500'),
        '\u0631\u0628',
      );
    });

    test('every font shows the Uthmani sample', () {
      for (final mode in ArabicFontMode.values) {
        expect(
          arabicFontSample(mode),
          arabicSampleWithoutAyahEnd(arabicSampleBismillahUthmani),
        );
      }
    });
  });

  group('saved values', () {
    test('nothing saved: Noorehuda font', () {
      final settings = arabicFontSettingsFromMap(const {});
      expect(settings, ArabicFontSettings.defaults);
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
        expect(settings.fontMode, ArabicFontMode.noorehudaText);
        expect(settings.fontSize, 30);
      },
    );

    test('a user who chose Uthmani + Hafs keeps it', () {
      final settings = arabicFontSettingsFromMap(const {
        'arabic_font.script_mode': 'uthmani',
        'arabic_font.font_mode': 'notoNaskh',
      });
      expect(settings.fontMode, ArabicFontMode.notoNaskh);
    });

    test('the oldest format still reads', () {
      final settings = arabicFontSettingsFromMap(const {
        'arabic_font.family': 'AmiriQuran',
      });
      expect(settings.fontMode, ArabicFontMode.amiriQuran);
    });

    test('the oldest format\'s IndoPak choice keeps the default font', () {
      final settings = arabicFontSettingsFromMap(const {
        'arabic_font.is_indopak': 'true',
      });
      expect(settings.fontMode, ArabicFontMode.noorehudaText);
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

  test('the standing fatha sits on its letter (খাড়া জবর)', () {
    // Tanzil: ع + fatha + tatweel + superscript alef.
    const tanzil = '\u0639\u064E\u0640\u0670\u0644';
    const onLetter = '\u0639\u0670\u0644';
    expect(QuranArabicText.displayTextFor(tanzil, 'Noorehuda'), onLetter);
    expect(QuranArabicText.displayTextFor(tanzil, 'NotoNaskhArabic'), onLetter);
    expect(QuranArabicText.displayTextFor(tanzil, 'ScheherazadeNew'), onLetter);
    // Hafs keeps the fatha (its own text), without the tatweel.
    expect(
      QuranArabicText.displayTextFor(tanzil, 'Hafs'),
      '\u0639\u064E\u0670\u0644',
    );
    // Text already in that form (as in the hadith duas) does not change.
    expect(QuranArabicText.displayTextFor(onLetter, 'Noorehuda'), onLetter);
  });

  test(
    'Noorehuda shows উল্টা পেশ and খাড়া জের, the Arabic fonts the Madani signs',
    () {
      // لَهُۥ and بِهِۦ in Tanzil: damma + small waw, kasra + small yeh.
      const lahu = '\u0644\u064E\u0647\u064F\u06E5';
      const bihi = '\u0628\u0650\u0647\u0650\u06E6';
      expect(
        QuranArabicText.displayTextFor(lahu, 'Noorehuda'),
        '\u0644\u064E\u0647\u0657',
      );
      expect(
        QuranArabicText.displayTextFor(bihi, 'Noorehuda'),
        '\u0628\u0650\u0647\u0656',
      );
      expect(QuranArabicText.displayTextFor(lahu, 'NotoNaskhArabic'), lahu);
      expect(QuranArabicText.displayTextFor(bihi, 'Hafs'), bihi);
    },
  );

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
    // The IndoPak script was removed: no script row, no IndoPak note.
    expect(find.text(l10n.arabicScriptTitle), findsNothing);
    expect(find.text(l10n.indopakFontSettingsNote), findsNothing);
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

  test('the lam of Allah has a standing fatha in every font', () {
    String allah(String word) => QuranArabicText.allahStandingFatha(word);
    // ٱللَّهِ, لِلَّهِ, ٱللَّهُمَّ: lam + shadda + standing fatha.
    expect(
      allah('\u0671\u0644\u0644\u0651\u064E\u0647\u0650'),
      '\u0671\u0644\u0644\u0651\u0670\u0647\u0650',
    );
    expect(
      allah('\u0644\u0650\u0644\u0651\u064E\u0647\u0650 '),
      '\u0644\u0650\u0644\u0651\u0670\u0647\u0650 ',
    );
    expect(
      allah('\u0671\u0644\u0644\u0651\u064E\u0647\u064F\u0645\u0651\u064E'),
      '\u0671\u0644\u0644\u0651\u0670\u0647\u064F\u0645\u0651\u064E',
    );
    // لَعَلَّهُمْ, لَّهُۥ and ٱللَّهْوِ are other words: unchanged.
    for (final other in [
      '\u0644\u064E\u0639\u064E\u0644\u0651\u064E\u0647\u064F\u0645\u0652',
      '\u0644\u0651\u064E\u0647\u064F\u06E5',
      '\u0671\u0644\u0644\u0651\u064E\u0647\u0652\u0648\u0650',
    ]) {
      expect(allah(other), other);
    }
    for (final font in ['Noorehuda', 'NotoNaskhArabic', 'Hafs', 'AmiriQuran']) {
      expect(
        QuranArabicText.displayTextFor(
          '\u0644\u0650\u0644\u0651\u064E\u0647\u0650',
          font,
        ),
        contains('\u0644\u0651\u0670\u0647'),
      );
    }
  });

  test('in easy mode the size buttons start from the size on screen', () {
    const easy = ArabicFontSettings(
      fontSize: 26,
      fontMode: ArabicFontMode.noorehudaText,
      banglaSize: 14,
      easyMode: true,
    );
    // 26 is saved, 40 is shown: − stops at 40, + goes on from 40.
    expect(easy.effective.fontSize, ArabicFontSettings.easyFontSize);
    expect(easy.fontSizeFloor, ArabicFontSettings.easyFontSize);
    expect(easy.banglaSizeFloor, ArabicFontSettings.easyBanglaSize);
    expect(
      easy.copyWith(fontSize: easy.effective.fontSize + 2).effective.fontSize,
      ArabicFontSettings.easyFontSize + 2,
    );
    final plain = easy.copyWith(easyMode: false);
    expect(plain.fontSizeFloor, ArabicFontSettings.minFontSize);
    expect(plain.banglaSizeFloor, ArabicFontSettings.minBanglaSize);
  });
}
