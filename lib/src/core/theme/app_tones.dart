import 'package:flutter/material.dart';

import 'app_theme_tokens.dart';

/// One colour family worked out from the active theme: a deep [solid] for
/// icon backgrounds and filled buttons, a lighter [solidLight] for their
/// gradient, a soft [tint] for tiles, an [ink] for text and icons on the
/// tint, a [border], and [onSolid] for icons and text on [solid].
///
/// Nothing here is a fixed colour: every value comes from the theme's own
/// accents and surfaces, and the contrast is checked, so the same rule looks
/// right in all twelve themes (the owner, 2026-12-19).
@immutable
class AppTone {
  const AppTone({
    required this.solid,
    required this.solidLight,
    required this.tint,
    required this.ink,
    required this.border,
    required this.onSolid,
  });

  final Color solid;
  final Color solidLight;
  final Color tint;
  final Color ink;
  final Color border;
  final Color onSolid;

  LinearGradient get gradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [solidLight, solid],
  );
}

/// The three tone groups of the More page and Home's quick actions.
enum AppToneGroup { worship, day, progress }

/// The theme's three tones: [worship] from the primary accent, [day] from
/// the secondary accent (or a copper neighbour of the primary when both are
/// nearly the same hue), [progress] a quiet, less saturated primary.
@immutable
class AppTones {
  const AppTones({
    required this.worship,
    required this.day,
    required this.progress,
  });

  final AppTone worship;
  final AppTone day;
  final AppTone progress;

  AppTone of(AppToneGroup group) => switch (group) {
    AppToneGroup.worship => worship,
    AppToneGroup.day => day,
    AppToneGroup.progress => progress,
  };

  static final Expando<AppTones> _cache = Expando<AppTones>('appTones');

  /// The tones of [tokens], worked out once per tokens object.
  static AppTones of_(AppThemeTokens tokens) =>
      _cache[tokens] ??= AppTones.from(tokens);

  factory AppTones.from(AppThemeTokens tokens) {
    final dark = tokens.pageBackground.computeLuminance() < 0.2;
    final primary = tokens.primaryAccent;
    final secondary = tokens.secondaryAccent;
    final base = HSLColor.fromColor(primary);
    final second = _hueDistance(primary, secondary) >= 30
        ? secondary
        : base.withHue((base.hue - 20) % 360).toColor();
    final quiet = base
        .withSaturation((base.saturation * 0.42).clamp(0.0, 1.0))
        .toColor();
    AppTone make(Color c) => toneFrom(
      c,
      dark: dark,
      surface: tokens.elevatedCardBackground,
      onSolid: tokens.textInverse,
    );
    return AppTones(
      worship: make(primary),
      day: make(second),
      progress: make(quiet),
    );
  }

  /// Works out one [AppTone] from [color]. Light themes deepen it until
  /// [onSolid] reads on it (4.6:1); dark themes lighten it (6:1). The ink
  /// is pushed until it reads on the tint (5:1).
  static AppTone toneFrom(
    Color color, {
    required bool dark,
    required Color surface,
    required Color onSolid,
  }) {
    final hsl = HSLColor.fromColor(color);
    var hue = hsl.hue;
    final sat = hsl.saturation.clamp(0.0, 0.82);
    var light = hsl.lightness;
    if (!dark && hue >= 38 && hue <= 66 && light > 0.40) {
      // A darkened yellow leans warm so it reads as gold, not olive.
      hue -= 6;
    }
    Color at(double l) =>
        HSLColor.fromAHSL(1, hue, sat, l.clamp(0.0, 1.0)).toColor();

    if (!dark) {
      var l = light > 0.50 ? 0.50 : light;
      while (_contrast(onSolid, at(l)) < 4.6 && l > 0.05) {
        l -= 0.01;
      }
      final solid = at(l);
      final tint = Color.alphaBlend(solid.withValues(alpha: 0.10), surface);
      var li = l;
      while (_contrast(at(li), tint) < 5.0 && li > 0.05) {
        li -= 0.01;
      }
      return AppTone(
        solid: solid,
        solidLight: at(l + 0.08),
        tint: tint,
        ink: at(li),
        border: Color.alphaBlend(solid.withValues(alpha: 0.22), surface),
        onSolid: onSolid,
      );
    }
    var l = light < 0.55 ? 0.55 : light;
    while (_contrast(onSolid, at(l)) < 6.0 && l < 0.95) {
      l += 0.01;
    }
    final solid = at(l);
    final tint = Color.alphaBlend(solid.withValues(alpha: 0.16), surface);
    var li = l < 0.66 ? 0.66 : l;
    while (_contrast(at(li), tint) < 5.0 && li < 0.97) {
      li += 0.01;
    }
    light = l;
    return AppTone(
      solid: solid,
      solidLight: at(light + 0.06),
      tint: tint,
      ink: at(li),
      border: Color.alphaBlend(solid.withValues(alpha: 0.30), surface),
      onSolid: onSolid,
    );
  }

  static double _contrast(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final hi = la > lb ? la : lb;
    final lo = la > lb ? lb : la;
    return (hi + 0.05) / (lo + 0.05);
  }

  /// WCAG contrast of [a] on [b]; used by the theme tests.
  static double contrast(Color a, Color b) => _contrast(a, b);

  static double _hueDistance(Color a, Color b) {
    final d = (HSLColor.fromColor(a).hue - HSLColor.fromColor(b).hue).abs();
    return d > 180 ? 360 - d : d;
  }
}

extension AppTonesX on AppThemeTokens {
  /// The theme's tone groups (cached per theme).
  AppTones get tones => AppTones.of_(this);
}
