library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme_tokens.dart';

class PremiumPageScaffold extends StatelessWidget {
  const PremiumPageScaffold({
    super.key,
    this.header,
    this.children,
    this.child,
    this.padding,
    this.bottomPadding = 96,
    this.safeArea = true,
  }) : assert(
         children != null || child != null,
         'PremiumPageScaffold needs children or child.',
       );

  final Widget? header;
  final List<Widget>? children;
  final Widget? child;
  final EdgeInsetsGeometry? padding;
  final double bottomPadding;
  final bool safeArea;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final contentPadding =
        padding ??
        EdgeInsets.fromLTRB(
          tokens.pagePadding,
          tokens.pagePadding,
          tokens.pagePadding,
          bottomPadding,
        );
    final body = child != null
        ? Padding(padding: contentPadding, child: child)
        : ListView(
            padding: contentPadding,
            children: [
              if (header != null) ...[
                header!,
                const SizedBox(height: AppSpacing.xl),
              ],
              ...children!,
            ],
          );

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: safeArea ? SafeArea(child: body) : body,
    );
  }
}

class PremiumScreenHeader extends StatelessWidget {
  const PremiumScreenHeader({
    required this.title,
    required this.subtitle,
    required this.icon,
    super.key,
    this.accent,
    this.leading,
    this.trailing,
    this.compact = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color? accent;
  final Widget? leading;
  final Widget? trailing;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final effectiveAccent = accent ?? tokens.primaryAccent;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.headerBackground,
        borderRadius: BorderRadius.circular(tokens.panelRadius),
        border: Border.all(color: tokens.borderColor),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(tokens.cardPadding),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: compact ? 56 : 76),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 12)],
              PremiumRoundIconBadge(
                icon: icon,
                accent: effectiveAccent,
                size: compact ? AppIconSizes.badge : tokens.iconBadgeSize,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.headlineSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      subtitle,
                      maxLines: compact ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                        height: 1.28,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: AppSpacing.md),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class PremiumDateSwitcher extends StatelessWidget {
  const PremiumDateSwitcher({
    required this.label,
    required this.sublabel,
    required this.onPrevious,
    required this.onNext,
    required this.previousTooltip,
    required this.nextTooltip,
    super.key,
    this.showTodayButton = false,
    this.onToday,
    this.todayLabel,
  });

  final String label;
  final String sublabel;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final String previousTooltip;
  final String nextTooltip;
  final bool showTodayButton;
  final VoidCallback? onToday;
  final String? todayLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return PremiumPanel(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        children: [
          PremiumSquareIconButton(
            icon: Icons.chevron_left_rounded,
            tooltip: previousTooltip,
            onPressed: onPrevious,
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  sublabel,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (showTodayButton && onToday != null)
                  TextButton(onPressed: onToday, child: Text(todayLabel ?? '')),
              ],
            ),
          ),
          PremiumSquareIconButton(
            icon: Icons.chevron_right_rounded,
            tooltip: nextTooltip,
            onPressed: onNext,
          ),
        ],
      ),
    );
  }
}

class PremiumPanel extends StatelessWidget {
  const PremiumPanel({
    required this.child,
    super.key,
    this.padding,
    this.background,
    this.accent,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? background;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final borderColor = accent == null
        ? tokens.borderColor
        : Color.alphaBlend(accent!.withValues(alpha: 0.22), tokens.borderColor);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: background ?? tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.panelRadius),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: padding ?? EdgeInsets.all(tokens.cardPadding),
        child: child,
      ),
    );
  }
}

class PremiumCard extends StatelessWidget {
  const PremiumCard({
    required this.child,
    super.key,
    this.padding,
    this.accent,
    this.onTap,
    this.onLongPress,
    this.selected = false,
    this.borderWidth = 1,
    this.glow = false,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? accent;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool selected;
  final double borderWidth;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final borderColor = selected
        ? tokens.borderStrongColor
        : accent == null
        ? tokens.borderColor
        : Color.alphaBlend(accent!.withValues(alpha: 0.18), tokens.borderColor);
    final fill = selected ? tokens.cardBackgroundSoft : tokens.cardBackground;
    final radius = BorderRadius.circular(tokens.cardRadius);

    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: radius,
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: tokens.shadowColor.withValues(alpha: 0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: Padding(
        padding: padding ?? EdgeInsets.all(tokens.cardPadding),
        child: child,
      ),
    );

    if (onTap == null && onLongPress == null) return card;

    return Material(
      color: tokens.cardBackground.withValues(alpha: 0),
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        onLongPress: onLongPress,
        child: card,
      ),
    );
  }
}

class PremiumProgressCard extends StatelessWidget {
  const PremiumProgressCard({
    required this.title,
    required this.subtitle,
    required this.progress,
    super.key,
    this.icon,
    this.accent,
    this.valueLabel,
    this.heroValue,
    this.heroSuffix,
    this.heroLabel,
    this.backgroundIcon,
    this.metrics = const [],
    this.footer,
  });

  final String title;
  final String subtitle;
  final double progress;
  final IconData? icon;
  final Color? accent;
  final String? valueLabel;
  final String? heroValue;
  final String? heroSuffix;
  final String? heroLabel;
  final IconData? backgroundIcon;
  final List<Widget> metrics;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final effectiveAccent = accent ?? tokens.progressFill;

    return PremiumCard(
      accent: effectiveAccent,
      child: Stack(
        children: [
          if (backgroundIcon != null)
            PositionedDirectional(
              top: -20,
              end: -10,
              child: Icon(
                backgroundIcon,
                color: effectiveAccent.withValues(alpha: 0.06),
                size: 128,
              ),
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (icon != null) ...[
                    PremiumRoundIconBadge(
                      icon: icon!,
                      accent: effectiveAccent,
                      size: AppIconSizes.xl,
                      iconSize: AppIconSizes.md,
                    ),
                    const SizedBox(width: AppSpacing.md),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleLarge?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (valueLabel != null) ...[
                    const SizedBox(width: AppSpacing.md),
                    PremiumMetricChip(
                      icon: Icons.insights_rounded,
                      label: valueLabel!,
                      accent: effectiveAccent,
                    ),
                  ],
                ],
              ),
              if (heroValue != null) ...[
                const SizedBox(height: AppSpacing.lg),
                RichText(
                  text: TextSpan(
                    style: textTheme.displaySmall?.copyWith(
                      color: effectiveAccent,
                      fontWeight: FontWeight.w900,
                    ),
                    children: [
                      TextSpan(text: heroValue),
                      if (heroSuffix != null)
                        TextSpan(
                          text: heroSuffix,
                          style: textTheme.headlineMedium?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                    ],
                  ),
                ),
                if (heroLabel != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    heroLabel!,
                    style: textTheme.titleMedium?.copyWith(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
              const SizedBox(height: AppSpacing.lg),
              PremiumProgressBar(progress: progress, accent: effectiveAccent),
              if (metrics.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: metrics,
                ),
              ],
              if (footer != null) ...[
                const SizedBox(height: AppSpacing.md),
                footer!,
              ],
            ],
          ),
        ],
      ),
    );
  }
}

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
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PremiumTimelineCheck extends StatelessWidget {
  const PremiumTimelineCheck({
    required this.isCompleted,
    required this.onTap,
    super.key,
    this.accent,
    this.size = 30,
  });

  final bool isCompleted;
  final VoidCallback onTap;
  final Color? accent;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;
    final effectiveAccent = accent ?? tokens.primaryAccent;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isCompleted ? effectiveAccent : tokens.cardBackground,
          border: Border.all(
            color: isCompleted ? effectiveAccent : tokens.borderColor,
            width: 2,
          ),
        ),
        child: isCompleted
            ? Icon(
                Icons.check_rounded,
                size: size * 0.6,
                color: colorScheme.onPrimary,
              )
            : null,
      ),
    );
  }
}

class PremiumCircleStatusBadge extends StatelessWidget {
  const PremiumCircleStatusBadge({
    required this.icon,
    super.key,
    this.accent,
    this.active = true,
    this.size = AppIconSizes.badge,
    this.iconSize,
    this.glow = false,
  });

  final IconData icon;
  final Color? accent;
  final bool active;
  final double size;
  final double? iconSize;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final effectiveAccent = accent ?? tokens.primaryAccent;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active
            ? effectiveAccent.withValues(alpha: 0.16)
            : tokens.cardBackground,
        border: Border.all(
          color: effectiveAccent.withValues(alpha: active ? 0.64 : 0.42),
          width: glow ? 2 : 1.4,
        ),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: effectiveAccent.withValues(alpha: 0.20),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: effectiveAccent, size: iconSize ?? size * 0.55),
    );
  }
}

class PremiumBottomNavBar extends StatelessWidget {
  const PremiumBottomNavBar({required this.items, super.key});

  final List<Widget> items;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: tokens.elevatedCardBackground,
            borderRadius: BorderRadius.circular(tokens.bottomNavRadius),
            border: Border.all(color: tokens.borderColor),
            boxShadow: [
              BoxShadow(
                color: tokens.shadowColor.withValues(alpha: 0.10),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: Row(children: items),
          ),
        ),
      ),
    );
  }
}

class PremiumBottomNavItem extends StatelessWidget {
  const PremiumBottomNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final iconColor = isSelected
        ? tokens.selectedNavColor
        : tokens.unselectedNavColor;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg + 4),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.xs + 2,
          ),
          decoration: BoxDecoration(
            color: isSelected
                ? tokens.selectedNavBackground
                : tokens.cardBackground.withValues(alpha: 0),
            borderRadius: BorderRadius.circular(AppRadius.lg + 4),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isSelected ? selectedIcon : icon,
                color: iconColor,
                size: 22,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: iconColor,
                  fontSize: 10.5,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PremiumInfoStrip extends StatelessWidget {
  const PremiumInfoStrip({
    required this.icon,
    required this.child,
    super.key,
    this.accent,
  });

  final IconData icon;
  final Widget child;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final effectiveAccent = accent ?? tokens.primaryAccent;

    return PremiumPanel(
      background: effectiveAccent.withValues(alpha: 0.06),
      accent: effectiveAccent,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: effectiveAccent, size: 22),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class PremiumProgressBar extends StatelessWidget {
  const PremiumProgressBar({
    required this.progress,
    super.key,
    this.accent,
    this.color,
    this.height = 10,
    this.withStarMarker = false,
  });

  final double progress;
  final Color? accent;
  final Color? color;
  final double height;
  final bool withStarMarker;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final clamped = progress.clamp(0.0, 1.0);
    final fill = accent ?? color ?? tokens.progressFill;

    return ClipRRect(
      borderRadius: BorderRadius.circular(tokens.pillRadius),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: tokens.progressTrack),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: clamped,
              child: ColoredBox(color: fill),
            ),
          ],
        ),
      ),
    );
  }
}

class PremiumRoundIconBadge extends StatelessWidget {
  const PremiumRoundIconBadge({
    required this.icon,
    super.key,
    this.accent,
    this.size = AppIconSizes.standard,
    this.iconSize = AppIconSizes.header,
  });

  final IconData icon;
  final Color? accent;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final effectiveAccent = accent ?? tokens.primaryAccent;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: effectiveAccent.withValues(alpha: 0.10),
        border: Border.all(color: effectiveAccent.withValues(alpha: 0.26)),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: effectiveAccent, size: iconSize),
    );
  }
}

class PremiumRoundBadge extends StatelessWidget {
  const PremiumRoundBadge({
    required this.icon,
    required this.color,
    super.key,
    this.size = AppIconSizes.badge,
    this.iconSize = 24,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return PremiumRoundIconBadge(
      icon: icon,
      accent: color,
      size: size,
      iconSize: iconSize,
    );
  }
}

class PremiumSquareIconButton extends StatelessWidget {
  const PremiumSquareIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    super.key,
    this.accent,
    this.color,
    this.size = AppIconSizes.badge,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color? accent;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final effectiveAccent = accent ?? color ?? tokens.textSecondary;
    final radius = BorderRadius.circular(AppRadius.md);

    return Tooltip(
      message: tooltip,
      child: Material(
        color: tokens.cardBackgroundSoft,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onPressed,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: tokens.borderColor),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: effectiveAccent, size: AppIconSizes.md),
          ),
        ),
      ),
    );
  }
}

class PremiumCircleIconButton extends StatelessWidget {
  const PremiumCircleIconButton({
    required this.icon,
    required this.onPressed,
    super.key,
    this.tooltip,
    this.color,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return PremiumSquareIconButton(
      icon: icon,
      tooltip: tooltip ?? '',
      onPressed: onPressed,
      accent: color,
      size: AppIconSizes.badge,
    );
  }
}

class PremiumPillButton extends StatelessWidget {
  const PremiumPillButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.accentColor,
    this.leadingIcon,
    this.trailingIcon,
  });

  final String label;
  final VoidCallback onPressed;
  final Color? accentColor;
  final IconData? leadingIcon;
  final IconData? trailingIcon;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final accent = accentColor ?? tokens.primaryAccent;

    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: tokens.textInverse,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.pillRadius),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (leadingIcon != null) ...[
            Icon(leadingIcon, size: AppIconSizes.option),
            const SizedBox(width: AppSpacing.sm),
          ],
          Flexible(
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          if (trailingIcon != null) ...[
            const SizedBox(width: AppSpacing.sm),
            Icon(trailingIcon, size: AppIconSizes.option),
          ],
        ],
      ),
    );
  }
}

class PremiumTextField extends StatelessWidget {
  const PremiumTextField({
    super.key,
    this.controller,
    this.labelText,
    this.hintText,
    this.errorText,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.minLines,
    this.maxLines = 1,
    this.prefixIcon,
    this.suffixIcon,
    this.autofocus = false,
    this.enabled,
    this.onChanged,
    this.onFieldSubmitted,
  });

  final TextEditingController? controller;
  final String? labelText;
  final String? hintText;
  final String? errorText;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final int? minLines;
  final int? maxLines;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final bool autofocus;
  final bool? enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      minLines: minLines,
      maxLines: maxLines,
      autofocus: autofocus,
      enabled: enabled,
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText,
        errorText: errorText,
        prefixIcon: prefixIcon == null
            ? null
            : Icon(prefixIcon, color: tokens.textSecondary),
        suffixIcon: suffixIcon,
      ),
    );
  }
}

class PremiumSearchField extends StatelessWidget {
  const PremiumSearchField({
    required this.controller,
    required this.hintText,
    super.key,
    this.clearTooltip,
  });

  final TextEditingController controller;
  final String hintText;
  final String? clearTooltip;

  @override
  Widget build(BuildContext context) {
    return PremiumTextField(
      controller: controller,
      hintText: hintText,
      prefixIcon: Icons.search_rounded,
      textInputAction: TextInputAction.search,
      suffixIcon: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) {
          if (value.text.isEmpty) return const SizedBox.shrink();
          return IconButton(
            tooltip: clearTooltip,
            onPressed: controller.clear,
            icon: const Icon(Icons.close_rounded),
          );
        },
      ),
    );
  }
}

class PremiumNumberField extends StatelessWidget {
  const PremiumNumberField({
    super.key,
    this.controller,
    this.labelText,
    this.hintText,
    this.errorText,
    this.validator,
    this.allowDecimal = false,
    this.textInputAction,
    this.autofocus = false,
    this.onChanged,
  });

  final TextEditingController? controller;
  final String? labelText;
  final String? hintText;
  final String? errorText;
  final FormFieldValidator<String>? validator;
  final bool allowDecimal;
  final TextInputAction? textInputAction;
  final bool autofocus;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return PremiumTextField(
      controller: controller,
      labelText: labelText,
      hintText: hintText,
      errorText: errorText,
      validator: validator,
      autofocus: autofocus,
      onChanged: onChanged,
      textInputAction: textInputAction,
      keyboardType: allowDecimal
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.number,
      inputFormatters: [
        if (allowDecimal)
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))
        else
          FilteringTextInputFormatter.digitsOnly,
      ],
    );
  }
}

class PremiumDropdownField<T> extends StatelessWidget {
  const PremiumDropdownField({
    required this.items,
    required this.itemLabelBuilder,
    required this.onChanged,
    super.key,
    this.value,
    this.labelText,
    this.validator,
  });

  final List<T> items;
  final String Function(T item) itemLabelBuilder;
  final ValueChanged<T?>? onChanged;
  final T? value;
  final String? labelText;
  final FormFieldValidator<T>? validator;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      decoration: InputDecoration(labelText: labelText),
      validator: validator,
      items: [
        for (final item in items)
          DropdownMenuItem<T>(value: item, child: Text(itemLabelBuilder(item))),
      ],
      onChanged: onChanged,
    );
  }
}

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
                    fontWeight: FontWeight.w900,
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
                    fontWeight: FontWeight.w800,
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

class PremiumSectionTitle extends StatelessWidget {
  const PremiumSectionTitle({required this.label, super.key, this.trailing});

  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class PremiumEmptyState extends StatelessWidget {
  const PremiumEmptyState({
    required this.icon,
    required this.title,
    required this.body,
    super.key,
    this.accentColor,
    this.action,
  });

  final IconData icon;
  final String title;
  final String body;
  final Color? accentColor;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = accentColor ?? tokens.primaryAccent;

    return PremiumCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PremiumRoundIconBadge(icon: icon, accent: accent),
          const SizedBox(height: AppSpacing.lg),
          Text(
            title,
            style: textTheme.titleLarge?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            body,
            style: textTheme.bodyMedium?.copyWith(
              color: tokens.textSecondary,
              height: AppLineHeights.normal,
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: AppSpacing.lg),
            action!,
          ],
        ],
      ),
    );
  }
}

class PremiumLoadingCard extends StatelessWidget {
  const PremiumLoadingCard({super.key, this.accentColor});

  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final accent = accentColor ?? tokens.primaryAccent;

    return PremiumCard(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Center(child: CircularProgressIndicator(color: accent)),
      ),
    );
  }
}

class PremiumErrorCard extends StatelessWidget {
  const PremiumErrorCard({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return PremiumCard(
      accent: tokens.dangerColor,
      child: Row(
        children: [
          PremiumRoundIconBadge(
            icon: Icons.error_outline_rounded,
            accent: tokens.dangerColor,
            size: AppIconSizes.xl,
            iconSize: AppIconSizes.md,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              message,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

class PremiumBottomSheet extends StatelessWidget {
  const PremiumBottomSheet({
    required this.children,
    super.key,
    this.controller,
    this.title,
    this.subtitle,
  });

  final ScrollController? controller;
  final String? title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.bottomSheetBackground,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(tokens.panelRadius),
        ),
        border: Border.all(color: tokens.borderColor),
      ),
      child: ListView(
        controller: controller,
        padding: EdgeInsets.fromLTRB(
          tokens.pagePadding,
          AppSpacing.md,
          tokens.pagePadding,
          AppSpacing.xl,
        ),
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: tokens.borderStrongColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          if (title != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              title!,
              style: textTheme.headlineSmall?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
          if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              subtitle!,
              style: textTheme.bodyMedium?.copyWith(
                color: tokens.textSecondary,
                height: AppLineHeights.normal,
              ),
            ),
          ],
          if (title != null || subtitle != null)
            const SizedBox(height: AppSpacing.lg),
          ...children,
        ],
      ),
    );
  }
}

class PremiumCategoryChip extends StatelessWidget {
  const PremiumCategoryChip({
    required this.label,
    super.key,
    this.selected = false,
    this.accent,
    this.onSelected,
    this.icon,
  });

  final String label;
  final bool selected;
  final Color? accent;
  final ValueChanged<bool>? onSelected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final effectiveAccent = accent ?? tokens.primaryAccent;

    return FilterChip(
      selected: selected,
      onSelected: onSelected,
      avatar: icon == null ? null : Icon(icon, size: AppIconSizes.sm),
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      backgroundColor: tokens.cardBackgroundSoft,
      selectedColor: effectiveAccent.withValues(alpha: 0.12),
      checkmarkColor: effectiveAccent,
      side: BorderSide(
        color: selected
            ? effectiveAccent.withValues(alpha: 0.34)
            : tokens.borderColor,
      ),
      labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: selected ? effectiveAccent : tokens.textSecondary,
        fontWeight: FontWeight.w800,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.pillRadius),
      ),
    );
  }
}

class PremiumListCard extends StatelessWidget {
  const PremiumListCard({
    required this.leading,
    required this.title,
    super.key,
    this.subtitle,
    this.trailing,
    this.accent,
    this.onTap,
    this.selected = false,
  });

  final Widget leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Color? accent;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return PremiumCard(
      accent: accent,
      selected: selected,
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          leading,
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                      height: AppLineHeights.normal,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpacing.md),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class PremiumCounterCard extends StatelessWidget {
  const PremiumCounterCard({
    required this.value,
    required this.label,
    super.key,
    this.icon,
    this.accent,
    this.footer,
  });

  final String value;
  final String label;
  final IconData? icon;
  final Color? accent;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final effectiveAccent = accent ?? tokens.primaryAccent;

    return PremiumCard(
      accent: effectiveAccent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            PremiumRoundIconBadge(icon: icon!, accent: effectiveAccent),
            const SizedBox(height: AppSpacing.lg),
          ],
          Text(
            value,
            style: textTheme.displaySmall?.copyWith(
              color: effectiveAccent,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            label,
            style: textTheme.bodyMedium?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (footer != null) ...[
            const SizedBox(height: AppSpacing.lg),
            footer!,
          ],
        ],
      ),
    );
  }
}

class PremiumActionCard extends StatelessWidget {
  const PremiumActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
    this.accent,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final effectiveAccent = accent ?? tokens.primaryAccent;

    return PremiumListCard(
      leading: PremiumRoundIconBadge(icon: icon, accent: effectiveAccent),
      title: title,
      subtitle: subtitle,
      accent: effectiveAccent,
      onTap: onTap,
      trailing: Icon(Icons.chevron_right_rounded, color: tokens.textSecondary),
    );
  }
}

class PremiumStatCard extends StatelessWidget {
  const PremiumStatCard({
    required this.icon,
    required this.title,
    required this.value,
    super.key,
    this.subtitle,
    this.accent,
  });

  final IconData icon;
  final String title;
  final String value;
  final String? subtitle;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final effectiveAccent = accent ?? tokens.primaryAccent;

    return PremiumCard(
      accent: effectiveAccent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          PremiumRoundIconBadge(icon: icon, accent: effectiveAccent),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    subtitle!,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Text(
            value,
            style: textTheme.titleLarge?.copyWith(
              color: effectiveAccent,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class PremiumSettingTile extends StatelessWidget {
  const PremiumSettingTile({
    required this.icon,
    required this.title,
    super.key,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.accent,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final effectiveAccent = accent ?? context.tokens.settingsAccent;

    return PremiumListCard(
      leading: PremiumRoundIconBadge(
        icon: icon,
        accent: effectiveAccent,
        size: AppIconSizes.badge,
      ),
      title: title,
      subtitle: subtitle,
      trailing: trailing,
      onTap: onTap,
      accent: effectiveAccent,
    );
  }
}
