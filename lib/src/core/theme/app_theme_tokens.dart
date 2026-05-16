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
}

@immutable
class AppThemeTokens extends ThemeExtension<AppThemeTokens> {
  const AppThemeTokens({
    required this.surfaceMuted,
    required this.outlineSubtle,
    required this.success,
    required this.warning,
    required this.prayer,
    required this.amal,
    required this.dhikr,
    required this.dua,
  });

  final Color surfaceMuted;
  final Color outlineSubtle;
  final Color success;
  final Color warning;
  final Color prayer;
  final Color amal;
  final Color dhikr;
  final Color dua;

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
    );
  }

  @override
  AppThemeTokens lerp(ThemeExtension<AppThemeTokens>? other, double t) {
    if (other is! AppThemeTokens) {
      return this;
    }

    return AppThemeTokens(
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      outlineSubtle: Color.lerp(outlineSubtle, other.outlineSubtle, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      prayer: Color.lerp(prayer, other.prayer, t)!,
      amal: Color.lerp(amal, other.amal, t)!,
      dhikr: Color.lerp(dhikr, other.dhikr, t)!,
      dua: Color.lerp(dua, other.dua, t)!,
    );
  }
}

extension AppThemeContext on BuildContext {
  AppThemeTokens get tokens => Theme.of(this).extension<AppThemeTokens>()!;
}
