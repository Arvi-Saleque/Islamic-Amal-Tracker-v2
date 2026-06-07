import 'package:flutter/material.dart';
import '../../../core/theme/app_theme_tokens.dart';

/// Helper to map IAM theme tokens to the Showcase UI elements.
class IamShowcaseTheme {
  const IamShowcaseTheme._();

  static const double tooltipBorderRadius = 24.0;
  static const double targetBorderRadius = 12.0;

  static EdgeInsets get tooltipPadding => const EdgeInsets.all(AppSpacing.md);

  static Color overlayColor(BuildContext context) {
    return context.tokens.pageBackground.withValues(alpha: 0.85);
  }

  static Color tooltipBackgroundColor(BuildContext context) {
    return context.tokens.elevatedCardBackground;
  }

  static TextStyle titleStyle(BuildContext context) {
    return Theme.of(context).textTheme.titleMedium!.copyWith(
      color: context.tokens.primaryAccent,
      fontWeight: FontWeight.w700,
    );
  }

  static TextStyle descriptionStyle(BuildContext context) {
    return Theme.of(context).textTheme.bodyMedium!.copyWith(
      color: context.tokens.textPrimary,
      height: 1.4,
    );
  }

  static Color progressTrackColor(BuildContext context) {
    return context.tokens.primaryAccent.withValues(alpha: 0.1);
  }

  static Color progressValueColor(BuildContext context) {
    return context.tokens.primaryAccent;
  }

  static TextStyle progressTextStyle(BuildContext context) {
    return Theme.of(context).textTheme.labelSmall!.copyWith(
      color: context.tokens.textSecondary,
      fontWeight: FontWeight.w500,
    );
  }
}
