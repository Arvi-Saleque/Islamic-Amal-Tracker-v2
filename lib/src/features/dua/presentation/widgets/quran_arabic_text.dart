import 'package:flutter/foundation.dart' show visibleForTesting;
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
  });

  final String text;
  final double fontSize;
  final ArabicFontMode fontMode;
  final Color? color;
  final String? searchQuery;
  final TextAlign textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  /// The font for [fontMode]. IndoPak text needs the IndoPak Nastaleeq font:
  /// it uses private-use code points that only that font has (Hafs and
  /// Noorehuda show boxes for them). Uthmani text defaults to the KFGQPC Hafs
  /// font; Noorehuda can't show the Uthmani alef wasla.
  @visibleForTesting
  static String fontFamilyFor(ArabicFontMode fontMode) {
    return switch (fontMode) {
      ArabicFontMode.noorehuda => 'QuranIndopak',
      ArabicFontMode.amiriQuran => 'AmiriQuran',
      ArabicFontMode.scheherazade => 'ScheherazadeNew',
      ArabicFontMode.notoNaskh => 'Hafs',
    };
  }

  static const _fallbackFonts = ['Hafs', 'QuranIndopak', 'NotoNaskhArabic'];

  @override
  Widget build(BuildContext context) {
    final fontFamily = fontFamilyFor(fontMode);
    final textColor = color ?? Theme.of(context).colorScheme.onSurface;

    final style = TextStyle(
      fontSize: fontSize,
      height: 1.9,
      fontWeight: FontWeight.w400,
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
        height: 1.9,
        fontSize: fontSize,
      ),
    );
  }
}
