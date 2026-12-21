import 'package:flutter/material.dart';

import 'app_theme_tokens.dart';

/// The colours a user picks for their own marks (Quran collections now,
/// ayah highlights next). Stored by [id], so a stored mark keeps its
/// meaning when a shade changes.
enum AppMarkColor {
  gold('gold'),
  teal('teal'),
  blue('blue'),
  purple('purple'),
  pink('pink'),
  orange('orange');

  const AppMarkColor(this.id);

  /// Stored with the mark; never change one.
  final String id;

  static AppMarkColor byId(Object? id) => AppMarkColor.values.firstWhere(
    (c) => c.id == id,
    orElse: () => AppMarkColor.gold,
  );
}

/// The one place the mark colours are defined. Gold is the theme's own
/// accent (the Quran's), so it follows every theme; the others have a
/// light-theme and a dark-theme shade, and their surfaces and text are
/// worked out from the theme's tokens.
class AppMarkPalette {
  const AppMarkPalette._();

  static const Map<AppMarkColor, Color> _light = {
    AppMarkColor.teal: Color(0xFF14937F),
    AppMarkColor.blue: Color(0xFF2F72C4),
    AppMarkColor.purple: Color(0xFF8457C9),
    AppMarkColor.pink: Color(0xFFD25D7C),
    AppMarkColor.orange: Color(0xFFE07B2E),
  };

  static const Map<AppMarkColor, Color> _dark = {
    AppMarkColor.teal: Color(0xFF4CC3AE),
    AppMarkColor.blue: Color(0xFF6FA6EC),
    AppMarkColor.purple: Color(0xFFB395EC),
    AppMarkColor.pink: Color(0xFFEE8DA6),
    AppMarkColor.orange: Color(0xFFF2A15F),
  };
}

extension AppMarkColors on AppThemeTokens {
  /// Dark themes get the lighter shades.
  bool get _darkSurface => pageBackground.computeLuminance() < 0.25;

  /// The mark's own colour (a filled dot, an icon, a selected border).
  Color markColor(AppMarkColor color) => switch (color) {
    AppMarkColor.gold => duaAccent,
    _ => (_darkSurface ? AppMarkPalette._dark : AppMarkPalette._light)[color]!,
  };

  /// A soft surface in the mark's colour (an icon tile, a tag).
  Color markSoft(AppMarkColor color) =>
      Color.lerp(cardBackground, markColor(color), _darkSurface ? 0.22 : 0.16)!;

  /// The mark's colour as an icon or text on [markSoft]: moved toward
  /// [textPrimary] until it reads at least 3:1 (icons) on that surface.
  Color markInk(AppMarkColor color) {
    final base = markColor(color);
    final surface = markSoft(color);
    var c = base;
    for (var t = 0.1; _markContrast(c, surface) < 3.0 && t <= 1.0; t += 0.1) {
      c = Color.lerp(base, textPrimary, t)!;
    }
    return c;
  }

  /// A colour that reads on a filled [markColor] (a check on a swatch).
  Color markOn(AppMarkColor color) {
    final fill = markColor(color);
    return _markContrast(textPrimary, fill) >=
            _markContrast(pageBackground, fill)
        ? textPrimary
        : pageBackground;
  }
}

double _markContrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}
