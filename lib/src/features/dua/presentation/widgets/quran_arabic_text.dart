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
    return 'HafsWebsite018';
  }

  @override
  Widget build(BuildContext context) {
    final fontFamily = _getFontFamily();
    final textColor = color ?? Theme.of(context).colorScheme.onSurface;

    final style = TextStyle(
      fontSize: fontSize,
      height: 2.0,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
      fontFamily: fontFamily,
      color: textColor,
    );

    late final Widget content;

    if (searchQuery != null && searchQuery!.isNotEmpty) {
      content = DuaHighlightText(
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
    } else {
      content = Text(
        text,
        textDirection: TextDirection.rtl,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
        locale: const Locale('ar'),
        style: style,
      );
    }

    // The website renders the configured CSS font size directly. Flutter
    // otherwise applies Android's accessibility text scale on top of the
    // in-app Quran font-size setting, making the same Hafs glyphs look wider
    // and larger. Keep Quran text sizing controlled only by the app's own
    // Arabic font-size setting.
    return MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.noScaling),
      child: content,
    );
  }
}
