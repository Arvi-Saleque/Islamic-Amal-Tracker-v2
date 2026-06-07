import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumCategoryChip extends StatelessWidget {
  const PremiumCategoryChip({
    required this.label,
    super.key,
    this.selected = false,
    this.accent,
    this.onSelected,
    this.icon,
    this.customAvatar,
  });

  final String label;
  final bool selected;
  final Color? accent;
  final ValueChanged<bool>? onSelected;
  final IconData? icon;
  final Widget? customAvatar;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final effectiveAccent = accent ?? tokens.primaryAccent;

    return FilterChip(
      selected: selected,
      onSelected: onSelected,
      showCheckmark: false,
      avatar: customAvatar ??
          (icon == null
              ? null
              : Icon(
                  icon,
                  size: AppIconSizes.sm,
                  color: selected ? Colors.white : null,
                )),
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      backgroundColor: tokens.cardBackgroundSoft,
      selectedColor: effectiveAccent,
      checkmarkColor: effectiveAccent,
      side: BorderSide(
        color: selected ? Colors.transparent : tokens.borderColor,
      ),
      labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: selected ? Colors.white : tokens.textSecondary,
            fontWeight: FontWeight.w800,
          ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.pillRadius),
      ),
    );
  }
}
