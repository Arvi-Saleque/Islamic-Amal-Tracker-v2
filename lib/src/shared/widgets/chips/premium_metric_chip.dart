import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumMetricChip extends StatelessWidget {
  const PremiumMetricChip({
    required this.label,
    super.key,
    this.icon,
    this.value,
    this.accent,
    this.color,
    this.orientation = Axis.horizontal,
    this.onTap,
  });

  final IconData? icon;
  final String label;
  final String? value;
  final Color? accent;
  final Color? color;
  final Axis orientation;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final effectiveAccent = accent ?? color ?? tokens.primaryAccent;

    Widget chip;
    if (orientation == Axis.vertical) {
      chip = DecoratedBox(
        decoration: BoxDecoration(
          color: effectiveAccent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: effectiveAccent.withValues(alpha: 0.22)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, color: effectiveAccent, size: 22),
                const SizedBox(height: AppSpacing.xs),
              ],
              if (value != null)
                Text(
                  value!,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: effectiveAccent,
                  ),
                ),
              Text(
                label,
                style: textTheme.labelSmall?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      final text = value == null ? label : '$label: $value';
      chip = DecoratedBox(
        decoration: BoxDecoration(
          color: effectiveAccent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(tokens.pillRadius),
          border: Border.all(color: effectiveAccent.withValues(alpha: 0.22)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, color: effectiveAccent, size: AppIconSizes.chip),
                const SizedBox(width: AppSpacing.sm),
              ],
              Flexible(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: chip);
    }
    return chip;
  }
}
