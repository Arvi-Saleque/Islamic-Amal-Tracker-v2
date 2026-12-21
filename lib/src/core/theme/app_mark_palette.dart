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

/// The five soft colours an ayah can be highlighted in (Quran screen
/// 04). What each means is the user's own choice. Stored by [id].
enum AppHighlightColor {
  yellow('yellow'),
  green('green'),
  blue('blue'),
  purple('purple'),
  pink('pink');

  const AppHighlightColor(this.id);

  /// Stored with the highlight; never change one.
  final String id;

  static AppHighlightColor? byId(Object? id) {
    for (final c in AppHighlightColor.values) {
      if (c.id == id) return c;
    }
    return null;
  }
}

/// The highlight colours' accents, defined once: a light-theme and a
/// dark-theme shade. The soft tint behind a highlighted ayah and its
/// swatch are worked out from these and the theme's card colour, so the
/// ayah's own text colours never change.
class AppHighlightPalette {
  const AppHighlightPalette._();

  static const Map<AppHighlightColor, Color> _light = {
    AppHighlightColor.yellow: Color(0xFFE2B714),
    AppHighlightColor.green: Color(0xFF2E9E62),
    AppHighlightColor.blue: Color(0xFF3A86D4),
    AppHighlightColor.purple: Color(0xFF9466D6),
    AppHighlightColor.pink: Color(0xFFE0688A),
  };

  static const Map<AppHighlightColor, Color> _dark = {
    AppHighlightColor.yellow: Color(0xFFF0CF4E),
    AppHighlightColor.green: Color(0xFF6BCF96),
    AppHighlightColor.blue: Color(0xFF7DB4F0),
    AppHighlightColor.purple: Color(0xFFBC9BF0),
    AppHighlightColor.pink: Color(0xFFF29AB2),
  };
}

extension AppHighlightColors on AppThemeTokens {
  /// The thin accent line beside a highlighted ayah, and a picked
  /// swatch's ring.
  Color highlightAccent(AppHighlightColor color) => (_darkSurface
      ? AppHighlightPalette._dark
      : AppHighlightPalette._light)[color]!;

  /// The soft tint behind a highlighted ayah (text keeps its colour).
  Color highlightTint(AppHighlightColor color) => Color.lerp(
    cardBackground,
    highlightAccent(color),
    _darkSurface ? 0.16 : 0.14,
  )!;

  /// The swatch the user taps: a little stronger than the tint.
  Color highlightSwatch(AppHighlightColor color) => Color.lerp(
    cardBackground,
    highlightAccent(color),
    _darkSurface ? 0.45 : 0.38,
  )!;

  /// A tick drawn on a picked swatch.
  Color highlightInk(AppHighlightColor color) {
    final base = highlightAccent(color);
    final surface = highlightSwatch(color);
    var c = base;
    for (var t = 0.1; _markContrast(c, surface) < 3.0 && t <= 1.0; t += 0.1) {
      c = Color.lerp(base, textPrimary, t)!;
    }
    return c;
  }
}
