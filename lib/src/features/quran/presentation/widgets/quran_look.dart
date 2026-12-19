import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme_tokens.dart';

/// Colours of the Quran screens, worked out from the app's own theme
/// tokens so the Quran looks right in every theme (there is no separate
/// Quran theme).
extension QuranLook on AppThemeTokens {
  /// The Quran's accent: the theme's dua accent.
  Color get quranAccent => dua;

  /// A soft accent surface (the continue card, selected tabs, pills).
  Color get quranSoft => Color.lerp(cardBackground, quranAccent, 0.12)!;

  /// The accent as text or line colour: [quranAccent] moved toward
  /// [textPrimary] until it reads at least 4.5:1 on [quranSoft].
  Color get quranInk => readableOn(quranAccent, quranSoft);

  /// Text on a filled [quranAccent] button: the lighter or darker of the
  /// theme's text and page colours, whichever reads better.
  Color get quranOnAccent {
    final a = textPrimary;
    final b = pageBackground;
    return _contrast(a, quranAccent) >= _contrast(b, quranAccent) ? a : b;
  }

  /// The light tint on the ayah being read.
  Color get quranFocusTint => quranAccent.withValues(alpha: 0.09);

  /// [color] moved step by step toward [textPrimary] until it reads at
  /// least 4.5:1 on [background].
  Color readableOn(Color color, Color background) {
    var c = color;
    for (var t = 0.1; _contrast(c, background) < 4.5 && t <= 1.0; t += 0.1) {
      c = Color.lerp(color, textPrimary, t)!;
    }
    return c;
  }
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}
