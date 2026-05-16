library;

import 'package:flutter/material.dart';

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
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color? accent;
  final Widget? leading;
  final Widget? trailing;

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
          constraints: const BoxConstraints(minHeight: 76),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 12)],
              PremiumRoundIconBadge(icon: icon, accent: effectiveAccent),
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
                      maxLines: 2,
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
    this.selected = false,
    this.borderWidth = 1,
    this.glow = false,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? accent;
  final VoidCallback? onTap;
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

    if (onTap == null) return card;

    return Material(
      color: tokens.cardBackground.withValues(alpha: 0),
      borderRadius: radius,
      child: InkWell(borderRadius: radius, onTap: onTap, child: card),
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
    this.metrics = const [],
    this.footer,
  });

  final String title;
  final String subtitle;
  final double progress;
  final IconData? icon;
  final Color? accent;
  final String? valueLabel;
  final List<Widget> metrics;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final effectiveAccent = accent ?? tokens.progressFill;

    return PremiumCard(
      accent: effectiveAccent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                PremiumRoundIconBadge(
                  icon: icon!,
                  accent: effectiveAccent,
                  size: 40,
                  iconSize: 20,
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
    this.size = 48,
    this.iconSize = 22,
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
    this.size = 44,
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
    this.size = 44,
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
            child: Icon(icon, color: effectiveAccent, size: 20),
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
      size: 44,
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
            Icon(leadingIcon, size: 18),
            const SizedBox(width: AppSpacing.sm),
          ],
          Flexible(
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          if (trailingIcon != null) ...[
            const SizedBox(width: AppSpacing.sm),
            Icon(trailingIcon, size: 18),
          ],
        ],
      ),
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
                Icon(icon, color: effectiveAccent, size: 17),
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
              height: 1.35,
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
            size: 40,
            iconSize: 20,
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
        color: tokens.elevatedCardBackground,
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
                height: 1.35,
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
      avatar: icon == null ? null : Icon(icon, size: 16),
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
