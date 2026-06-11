import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';

class PremiumSegmentedOption<T> {
  const PremiumSegmentedOption({
    required this.value,
    required this.label,
    this.icon,
    this.accent,
  });

  final T value;
  final String label;
  final IconData? icon;
  final Color? accent;
}

class PremiumSegmentedControl<T> extends StatelessWidget {
  const PremiumSegmentedControl({
    required this.value,
    required this.options,
    required this.onChanged,
    super.key,
    this.accent,
  });

  final T value;
  final List<PremiumSegmentedOption<T>> options;
  final ValueChanged<T> onChanged;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final radius = BorderRadius.circular(AppRadius.md);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: tokens.borderColor),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Row(
          children: [
            for (var i = 0; i < options.length; i++)
              Expanded(
                child: _PremiumSegmentItem<T>(
                  option: options[i],
                  selected: options[i].value == value,
                  fallbackAccent: accent,
                  onTap: () => onChanged(options[i].value),
                  showDivider: i < options.length - 1,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PremiumSegmentItem<T> extends StatelessWidget {
  const _PremiumSegmentItem({
    required this.option,
    required this.selected,
    required this.onTap,
    required this.showDivider,
    this.fallbackAccent,
  });

  final PremiumSegmentedOption<T> option;
  final bool selected;
  final VoidCallback onTap;
  final bool showDivider;
  final Color? fallbackAccent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;
    final itemAccent = option.accent ?? fallbackAccent ?? tokens.primaryAccent;

    return InkWell(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: selected
              ? itemAccent.withValues(alpha: 0.14)
              : tokens.cardBackground.withValues(alpha: 0),
          border: showDivider
              ? BorderDirectional(
                  end: BorderSide(
                    color: colorScheme.outline.withValues(alpha: 0.14),
                  ),
                )
              : null,
        ),
        child: FittedBox(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (option.icon != null) ...[
                Icon(option.icon, size: AppIconSizes.option, color: itemAccent),
                const SizedBox(width: AppSpacing.xs),
              ],
              Text(
                option.label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: selected ? itemAccent : tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
