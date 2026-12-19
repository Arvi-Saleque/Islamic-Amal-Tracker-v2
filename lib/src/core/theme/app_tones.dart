import 'package:flutter/material.dart';

import 'app_theme_tokens.dart';

/// The colours of one tone group, every one an exact colour of the active
/// theme that other screens already use, so nothing new appears in any
/// theme (the owner, 2026-12-19: no invented shades).
///
/// - [solid]: the accent itself (filled badges, bars, the highlight dot),
///   as on the Home prayer card and the filled buttons.
/// - [onSolid]: text and icons on [solid] (the theme's onPrimary).
/// - [tint]: the theme's soft accent background (primaryContainer, the
///   selected bottom-bar item's background).
/// - [ink]: text and icons on [tint] (onPrimaryContainer).
/// - [border]: the theme's card border.
@immutable
class AppTone {
  const AppTone({
    required this.solid,
    required this.tint,
    required this.ink,
    required this.border,
    required this.onSolid,
  });

  final Color solid;
  final Color tint;
  final Color ink;
  final Color border;
  final Color onSolid;
}

/// The three tone groups of the More page and Home's quick actions.
enum AppToneGroup { worship, day, progress }

/// The theme's three tones: [worship] and [progress] on the primary accent
/// (Stats uses the primary accent too), [day] on the secondary accent.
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

  /// The tones of [tokens], made once per tokens object.
  static AppTones of_(AppThemeTokens tokens) =>
      _cache[tokens] ??= AppTones.from(tokens);

  factory AppTones.from(AppThemeTokens tokens) {
    final primary = AppTone(
      solid: tokens.primaryAccent,
      tint: tokens.selectedNavBackground,
      ink: tokens.textPrimary,
      border: tokens.borderColor,
      onSolid: tokens.textInverse,
    );
    return AppTones(
      worship: primary,
      day: AppTone(
        solid: tokens.secondaryAccent,
        tint: tokens.selectedNavBackground,
        ink: tokens.textPrimary,
        border: tokens.borderColor,
        onSolid: tokens.textInverse,
      ),
      progress: AppTone(
        solid: tokens.reportsAccent,
        tint: tokens.selectedNavBackground,
        ink: tokens.textPrimary,
        border: tokens.borderColor,
        onSolid: tokens.textInverse,
      ),
    );
  }
}

extension AppTonesX on AppThemeTokens {
  /// The theme's tone groups (cached per theme).
  AppTones get tones => AppTones.of_(this);
}
