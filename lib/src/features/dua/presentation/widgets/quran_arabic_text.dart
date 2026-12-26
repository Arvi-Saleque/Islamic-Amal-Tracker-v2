import 'package:flutter/material.dart';
import '../../../../core/theme/web_lazy_fonts.dart';
import '../../../settings/data/text_reading_settings_repository.dart';
import 'dua_highlight_text.dart';

class QuranArabicText extends StatelessWidget {
  const QuranArabicText({
    super.key,
    required this.text,
    required this.fontSize,
    required this.fontMode,
    this.color,
    this.searchQuery,
    this.textAlign = TextAlign.center,
    this.maxLines,
    this.overflow,
    this.bold = false,
    this.lineHeight = 1.9,
  });

  final String text;
  final double fontSize;
  final ArabicFontMode fontMode;
  final Color? color;
  final String? searchQuery;
  final TextAlign textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  /// Bold weight: the real bold of Hafs (KFGQPC Bold), Scheherazade and
  /// Noto Naskh, a drawn bold for the fonts that have none.
  final bool bold;
  final double lineHeight;

  /// The font for [fontMode]. [ArabicFontMode.noorehuda] was the IndoPak
  /// font (removed 2026-11-22: its licence did not allow shipping it); a
  /// saved one shows Noorehuda.
  static String fontFamilyFor(ArabicFontMode fontMode) {
    return switch (fontMode) {
      ArabicFontMode.noorehuda => 'Noorehuda',
      ArabicFontMode.amiriQuran => 'AmiriQuran',
      ArabicFontMode.scheherazade => 'ScheherazadeNew',
      ArabicFontMode.notoNaskh => 'Hafs',
      ArabicFontMode.noorehudaText => 'Noorehuda',
      ArabicFontMode.notoNaskhPlain => 'NotoNaskhArabic',
      ArabicFontMode.amiriColored => 'AmiriQuranColored',
    };
  }

  /// [text] as drawn in [fontFamily]. The stored text is never changed.
  /// - Noorehuda has no alef wasla (U+0671, in the Uthmani text); the plain
  ///   alef stands in for it there, as in IndoPak print.
  /// - Tanzil writes the standing fatha (খাড়া জবর) as fatha + tatweel +
  ///   superscript alef (عَـٰلَمِينَ). Only the mushaf fonts draw that well;
  ///   the others showed a fatha and a stray stroke (user's phone check
  ///   2026-11-22), so there it is the superscript alef on the letter, as in
  ///   IndoPak print (عٰلَمِينَ).
  /// - In Noorehuda (the South Asian font) the Madani small waw / small yeh
  ///   after damma / kasra (لَهُۥ, بِهِۦ) are shown as South Asian print
  ///   writes them: উল্টা পেশ (U+0657) and খাড়া জের (U+0656), لَهٗ, بِهٖ. The
  ///   other fonts keep the Madani signs, the right form for them.
  /// - The text writes the lam of "Allah" (ٱللَّهِ, لِلَّهِ, ٱللَّهُمَّ) with
  ///   shadda + fatha, and every font drew a plain fatha there; the fonts'
  ///   own Allah ligature only works on the bare word. In every font it is
  ///   shadda + standing fatha (اللّٰهِ), as Bangladeshi readers know it
  ///   (user's phone check 2026-11-22). لَعَلَّهُمْ, لَّهُۥ, ٱللَّهْوِ keep theirs.
  /// - KFGQPC Hafs draws U+06DF (Tanzil's "small high rounded zero" on a
  ///   silent alef, as in قَالُوٓا۟) as a separate base glyph, a ring after
  ///   the word; its own text uses U+06E0, a mark it places on the alef. Its
  ///   own text also has no tatweel before the superscript alef.
  static String displayTextFor(String text, String fontFamily) {
    final allah = allahStandingFatha(text);
    return switch (fontFamily) {
      'Noorehuda' => southAsianMarks(
        standingFathaOnLetter(allah),
      ).replaceAll('\u0671', '\u0627'),
      'Hafs' =>
        allah
            .replaceAll('\u06DF', '\u06E0')
            .replaceAll('\u064E\u0640\u0670', '\u064E\u0670'),
      _ => standingFathaOnLetter(allah),
    };
  }

  /// The fatha on the doubled lam of "Allah" as a standing fatha: a lam
  /// (with its marks), then lam + shadda + fatha, then ha with a vowel at
  /// the word's end, or ـهُمَّ (Allahumma).
  static String allahStandingFatha(String text) =>
      text.replaceAllMapped(_allahLam, (m) => '${m[1]}\u0644\u0651\u0670');

  static final _allahLam = RegExp(
    '(\u0644[\u064B-\u0652]*)\u0644\u0651\u064E'
    '(?=\u0647[\u064E-\u0650](?:\u0645\u0651|[^\u0621-\u064A]|\$))',
  );

  /// Fatha + tatweel + superscript alef (or any part of that run before the
  /// alef) as the superscript alef alone, on the letter before it.
  static String standingFathaOnLetter(String text) =>
      text.replaceAll(_standingFathaRun, '\u0670');

  static final _standingFathaRun = RegExp('\u064E?\u0640?\u0670');

  /// Damma + small waw as the inverted damma (উল্টা পেশ), kasra + small yeh
  /// as the subscript alef (খাড়া জের).
  static String southAsianMarks(String text) => text
      .replaceAll('\u064F\u06E5', '\u0657')
      .replaceAll('\u0650\u06E6', '\u0656');

  static const _fallbackFonts = ['Hafs', 'NotoNaskhArabic'];

  static final _hafsMissingPunctuation = RegExp('[،؛]');

  @override
  Widget build(BuildContext context) {
    final fontFamily = fontFamilyFor(fontMode);
    // The browser build downloads some Arabic fonts only when first drawn.
    ensureWebFont(fontFamily);
    final textColor = color ?? Theme.of(context).colorScheme.onSurface;
    final text = displayTextFor(this.text, fontFamily);

    final style = TextStyle(
      fontSize: fontSize,
      height: lineHeight,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      fontFamily: fontFamily,
      fontFamilyFallback: _fallbackFonts,
      color: textColor,
    );

    if (searchQuery != null && searchQuery!.isNotEmpty) {
      return DuaHighlightText(
        text: text,
        searchQuery: searchQuery!,
        textDirection: TextDirection.rtl,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
        style: style,
        highlightStyle: style.copyWith(
          backgroundColor: Theme.of(
            context,
          ).colorScheme.primary.withValues(alpha: 0.3),
        ),
      );
    }

    // The Hafs font draws the Arabic comma and semicolon as a dotted
    // circle (it is a mushaf font); hadith duas have them, so those two
    // come from Noto Naskh.
    final punctuation = fontFamily == 'Hafs'
        ? _hafsMissingPunctuation.allMatches(text).toList()
        : const <Match>[];
    if (punctuation.isNotEmpty) {
      final spans = <TextSpan>[];
      var start = 0;
      for (final match in punctuation) {
        if (match.start > start) {
          spans.add(TextSpan(text: text.substring(start, match.start)));
        }
        spans.add(
          TextSpan(
            text: match.group(0),
            style: const TextStyle(fontFamily: 'NotoNaskhArabic'),
          ),
        );
        start = match.end;
      }
      if (start < text.length) spans.add(TextSpan(text: text.substring(start)));
      return Text.rich(
        TextSpan(children: spans),
        textDirection: TextDirection.rtl,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
        locale: const Locale('ar'),
        style: style,
        strutStyle: StrutStyle(
          forceStrutHeight: false,
          height: lineHeight,
          fontSize: fontSize,
        ),
      );
    }

    return Text(
      text,
      textDirection: TextDirection.rtl,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      locale: const Locale('ar'),
      style: style,
      strutStyle: StrutStyle(
        forceStrutHeight: false,
        height: lineHeight,
        fontSize: fontSize,
      ),
    );
  }
}
