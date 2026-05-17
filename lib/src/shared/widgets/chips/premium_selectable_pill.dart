import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumSelectablePill extends StatelessWidget {
  const PremiumSelectablePill({
    required this.label,
    required this.selected,
    super.key,
    this.icon,
    this.accent,
    this.onTap,
    this.enabled = true,
    this.dense = false,
    this.filledWhenSelected = false,
  });

  final String label;
  final bool selected;
  final IconData? icon;
  final Color? accent;
  final VoidCallback? onTap;
  final bool enabled;
  final bool dense;
  final bool filledWhenSelected;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final effectiveAccent = accent ?? tokens.primaryAccent;
    final radius = BorderRadius.circular(tokens.pillRadius);
    final background = selected
        ? filledWhenSelected
              ? effectiveAccent
              : effectiveAccent.withValues(alpha: 0.12)
        : tokens.cardBackground;
    final foreground = selected && filledWhenSelected
        ? colorScheme.onPrimary
        : selected
        ? effectiveAccent
        : tokens.textPrimary;
    final borderColor = selected
        ? filledWhenSelected
              ? tokens.cardBackground.withValues(alpha: 0)
              : effectiveAccent.withValues(alpha: 0.42)
        : tokens.borderColor;

    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Material(
        color: background,
        borderRadius: radius,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: radius,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: borderColor),
              boxShadow: selected || dense
                  ? null
                  : [
                      BoxShadow(
                        color: tokens.shadowColor.withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: dense ? AppSpacing.sm : AppSpacing.md,
                vertical: dense ? AppSpacing.xs : AppSpacing.sm,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: dense ? 14 : 18, color: foreground),
                    SizedBox(width: dense ? AppSpacing.xs : AppSpacing.sm),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelLarge?.copyWith(
                        color: foreground,
                        fontWeight: selected
                            ? FontWeight.w900
                            : FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
