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

  String? _getFontFamily() {
    switch (fontMode) {
      case ArabicFontMode.noorehuda:
        return 'QuranIndopak';
      case ArabicFontMode.notoNaskh:
        return 'NotoNaskhArabic';
      case ArabicFontMode.amiriQuran:
        return 'AmiriQuran';
      case ArabicFontMode.scheherazade:
        return 'ScheherazadeNew';
    }
  }

  @override
  Widget build(BuildContext context) {
    final fontFamily = _getFontFamily();
    final textColor = color ?? Theme.of(context).colorScheme.onSurface;

    final style = TextStyle(
      fontSize: fontSize,
      height: 1.9,
      fontWeight: FontWeight.w400,
      fontFamily: fontFamily,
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
