import 'package:flutter/material.dart';

class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

class AppRadius {
  const AppRadius._();

  static const double sm = 6;
  static const double md = 8;
  static const double lg = 12;

  // Shared radii used by premium widgets so every screen uses identical values.
  static const double card = 16; // cards / panels
  static const double pill = 40; // pill buttons / category chips
  static const double badge = 99; // circle badges
}

@immutable
class AppThemeTokens extends ThemeExtension<AppThemeTokens> {
  const AppThemeTokens({
    // ── Surface / layout ──────────────────────────────────────────────────────
    required this.surfaceMuted,
    required this.outlineSubtle,

    // ── Section accent colours ─────────────────────────────────────────────
    required this.success,
    required this.warning,
    required this.prayer,
    required this.amal,
    required this.dhikr,
    required this.dua,

    // ── Navigation ─────────────────────────────────────────────────────────
    required this.selectedNavBackground,
    required this.selectedNavForeground,
    required this.unselectedNavForeground,

    // ── Cards / elevation ──────────────────────────────────────────────────
    required this.cardShadow,

    // ── Progress bars ──────────────────────────────────────────────────────
    required this.progressTrack,
  });

  final Color surfaceMuted;
  final Color outlineSubtle;
  final Color success;
  final Color warning;
  final Color prayer;
  final Color amal;
  final Color dhikr;
  final Color dua;

  final Color selectedNavBackground;
  final Color selectedNavForeground;
  final Color unselectedNavForeground;

  final Color cardShadow;
  final Color progressTrack;

  @override
  AppThemeTokens copyWith({
    Color? surfaceMuted,
    Color? outlineSubtle,
    Color? success,
    Color? warning,
    Color? prayer,
    Color? amal,
    Color? dhikr,
    Color? dua,
    Color? selectedNavBackground,
    Color? selectedNavForeground,
    Color? unselectedNavForeground,
    Color? cardShadow,
    Color? progressTrack,
  }) {
    return AppThemeTokens(
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      outlineSubtle: outlineSubtle ?? this.outlineSubtle,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      prayer: prayer ?? this.prayer,
      amal: amal ?? this.amal,
      dhikr: dhikr ?? this.dhikr,
      dua: dua ?? this.dua,
      selectedNavBackground:
          selectedNavBackground ?? this.selectedNavBackground,
      selectedNavForeground:
          selectedNavForeground ?? this.selectedNavForeground,
      unselectedNavForeground:
          unselectedNavForeground ?? this.unselectedNavForeground,
      cardShadow: cardShadow ?? this.cardShadow,
      progressTrack: progressTrack ?? this.progressTrack,
    );
  }

  @override
  AppThemeTokens lerp(ThemeExtension<AppThemeTokens>? other, double t) {
    if (other is! AppThemeTokens) return this;

    return AppThemeTokens(
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      outlineSubtle: Color.lerp(outlineSubtle, other.outlineSubtle, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      prayer: Color.lerp(prayer, other.prayer, t)!,
      amal: Color.lerp(amal, other.amal, t)!,
      dhikr: Color.lerp(dhikr, other.dhikr, t)!,
      dua: Color.lerp(dua, other.dua, t)!,
      selectedNavBackground: Color.lerp(
        selectedNavBackground,
        other.selectedNavBackground,
        t,
      )!,
      selectedNavForeground: Color.lerp(
        selectedNavForeground,
        other.selectedNavForeground,
        t,
      )!,
      unselectedNavForeground: Color.lerp(
        unselectedNavForeground,
        other.unselectedNavForeground,
        t,
      )!,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t)!,
      progressTrack: Color.lerp(progressTrack, other.progressTrack, t)!,
    );
  }
}

extension AppThemeContext on BuildContext {
  AppThemeTokens get tokens => Theme.of(this).extension<AppThemeTokens>()!;
}
