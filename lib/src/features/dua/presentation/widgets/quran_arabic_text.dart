import 'package:flutter/material.dart';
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

  /// The font for [fontMode]. IndoPak Quran text needs the IndoPak
  /// Nastaleeq font ([ArabicFontMode.noorehuda], a legacy name): it uses
  /// private-use code points that only that font has.
  static String fontFamilyFor(ArabicFontMode fontMode) {
    return switch (fontMode) {
      ArabicFontMode.noorehuda => 'QuranIndopak',
      ArabicFontMode.amiriQuran => 'AmiriQuran',
      ArabicFontMode.scheherazade => 'ScheherazadeNew',
      ArabicFontMode.notoNaskh => 'Hafs',
      ArabicFontMode.noorehudaText => 'Noorehuda',
      ArabicFontMode.notoNaskhPlain => 'NotoNaskhArabic',
      ArabicFontMode.amiriColored => 'AmiriQuranColored',
    };
  }

  /// [text] as drawn in [fontFamily]. Noorehuda has no alef wasla (U+0671,
  /// in the Uthmani text); the plain alef stands in for it there, as in
  /// IndoPak print. The stored text is never changed.
  static String displayTextFor(String text, String fontFamily) =>
      switch (fontFamily) {
        'Noorehuda' => text.replaceAll('\u0671', '\u0627'),
        // KFGQPC Hafs draws U+06DF (Tanzil's "small high rounded zero" on a
        // silent alef, as in قَالُوٓا۟) as a separate base glyph, a ring after
        // the word; its own text uses U+06E0, a mark it places on the alef.
        'Hafs' => text.replaceAll('\u06DF', '\u06E0'),
        _ => text,
      };

  static const _fallbackFonts = ['Hafs', 'QuranIndopak', 'NotoNaskhArabic'];

  static final _hafsMissingPunctuation = RegExp('[،؛]');

  @override
  Widget build(BuildContext context) {
    final fontFamily = fontFamilyFor(fontMode);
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
