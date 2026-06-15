import 'package:flutter/material.dart';
import '../../../settings/data/arabic_font_settings_repository.dart';

class QuranArabicText extends StatelessWidget {
  const QuranArabicText({
    super.key,
    required this.text,
    required this.fontSize,
    required this.fontMode,
    this.color,
  });

  final String text;
  final double fontSize;
  final ArabicFontMode fontMode;
  final Color? color;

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

    return Text(
      text,
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
      locale: const Locale('ar'),
      style: TextStyle(
        fontSize: fontSize,
        height: 1.9,
        fontWeight: FontWeight.w400,
        fontFamily: fontFamily,
        color: textColor,
      ),
      strutStyle: StrutStyle(
        forceStrutHeight: false,
        height: 1.9,
        fontSize: fontSize,
      ),
    );
  }
}
