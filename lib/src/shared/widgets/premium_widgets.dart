/// Shared premium widget library.
///
/// Every widget here reads colours exclusively from
///   - [Theme.of(context).colorScheme]
///   - [context.tokens]  (AppThemeTokens extension)
///
/// No raw [Color] literals appear in this file.  All screens should use
/// these widgets instead of maintaining per-screen duplicates.
library;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme_tokens.dart';

// ─── Panel / Card ────────────────────────────────────────────────────────────

/// A surface card with a consistent border, radius and subtle drop-shadow.
///
/// Use [accent] to tint the border with a section colour; omit it for a
/// purely neutral border ([tokens.outlineSubtle]).
class PremiumCard extends StatelessWidget {
  const PremiumCard({
    required this.child,
    super.key,
    this.accent,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.borderWidth = 1.0,
    this.glow = false,
  });

  final Widget child;
  final Color? accent;
  final EdgeInsetsGeometry padding;
  final double borderWidth;

  /// When [true] a subtle glow box-shadow is added using [accent].
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final effectiveBorder =
        accent?.withValues(alpha: 0.42) ?? tokens.outlineSubtle;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: effectiveBorder, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: tokens.cardShadow.withValues(alpha: glow ? 0.10 : 0.05),
            blurRadius: glow ? 18 : 8,
            offset: const Offset(0, 4),
          ),
          if (glow && accent != null)
            BoxShadow(
              color: accent!.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// A tinted panel — uses [surfaceMuted] as background instead of surface.
class PremiumPanel extends StatelessWidget {
  const PremiumPanel({
    required this.child,
    super.key,
    this.accent,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
  });

  final Widget child;
  final Color? accent;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final effectiveBorder =
        accent?.withValues(alpha: 0.35) ?? tokens.outlineSubtle;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: effectiveBorder),
        boxShadow: [
          BoxShadow(
            color: tokens.cardShadow.withValues(alpha: 0.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

// ─── Progress ────────────────────────────────────────────────────────────────

/// A uniform progress bar used across all feature screens.
class PremiumProgressBar extends StatelessWidget {
  const PremiumProgressBar({
    required this.progress,
    required this.color,
    super.key,
    this.height = 10,
    this.withStarMarker = false,
  });

  final double progress;
  final Color color;
  final double height;

  /// Show a ★ marker at the progress head (used on the Amal hero card).
  final bool withStarMarker;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final clamped = progress.clamp(0.0, 1.0);

    if (!withStarMarker) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: LinearProgressIndicator(
          minHeight: height,
          value: clamped,
          color: color,
          backgroundColor: tokens.progressTrack,
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return SizedBox(
          height: height + 6,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Track
              Positioned.fill(
                top: 3,
                bottom: 3,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: tokens.progressTrack,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                ),
              ),
              // Fill
              FractionallySizedBox(
                widthFactor: clamped,
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 3),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [color.withValues(alpha: 0.85), color],
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                ),
              ),
              // Star marker
              if (clamped > 0)
                Positioned(
                  left: (width * clamped) - 10,
                  top: -2,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Theme.of(context).colorScheme.surface,
                      border: Border.all(color: color, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: Icon(Icons.star_rounded, size: 12, color: color),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ─── Icon badge ──────────────────────────────────────────────────────────────

/// A circular icon badge — accent tinted background with accent border.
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
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.14),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: SizedBox(
        width: size,
        height: size,
        child: Icon(icon, color: color, size: iconSize),
      ),
    );
  }
}

// ─── Icon button ─────────────────────────────────────────────────────────────

/// A 48×48 square icon button — surface background, outline border.
class PremiumSquareIconButton extends StatelessWidget {
  const PremiumSquareIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    super.key,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final effectiveColor = color ?? colorScheme.onSurface;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onPressed,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: tokens.outlineSubtle),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: effectiveColor),
          ),
        ),
      ),
    );
  }
}

// ─── Circle icon button ───────────────────────────────────────────────────────

/// A 44×44 circular icon button — surface background, outline border.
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
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final effectiveColor = color ?? colorScheme.onSurface;
    final content = Material(
      color: colorScheme.surface,
      shape: const CircleBorder(),
      elevation: 0,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: tokens.outlineSubtle),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 20, color: effectiveColor),
        ),
      ),
    );

    return tooltip != null
        ? Tooltip(message: tooltip!, child: content)
        : content;
  }
}

// ─── Metric chip ─────────────────────────────────────────────────────────────

/// A small pill-shaped chip showing an icon + "label: value" text.
class PremiumMetricChip extends StatelessWidget {
  const PremiumMetricChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    super.key,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: color.withValues(alpha: 0.42)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: AppSpacing.sm),
            Text(
              '$label: $value',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Pill button ─────────────────────────────────────────────────────────────

/// A full-width gradient pill button — uses [accentColor] as the fill.
class PremiumPillButton extends StatelessWidget {
  const PremiumPillButton({
    required this.label,
    required this.accentColor,
    required this.onPressed,
    super.key,
    this.leadingIcon = Icons.auto_awesome_rounded,
    this.trailingIcon = Icons.add_rounded,
  });

  final String label;
  final Color accentColor;
  final VoidCallback onPressed;
  final IconData leadingIcon;
  final IconData trailingIcon;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        onTap: onPressed,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                accentColor,
                Color.lerp(accentColor, colorScheme.onSurface, 0.14) ??
                    accentColor,
              ],
            ),
            borderRadius: BorderRadius.circular(AppRadius.pill),
            boxShadow: [
              BoxShadow(
                color: accentColor.withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: 14,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(leadingIcon, color: colorScheme.onPrimary, size: 18),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Text(
                    label,
                    style: textTheme.titleMedium?.copyWith(
                      color: colorScheme.onPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colorScheme.onPrimary.withValues(alpha: 0.20),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    trailingIcon,
                    color: colorScheme.onPrimary,
                    size: 18,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Section title ────────────────────────────────────────────────────────────

/// A section heading row optionally followed by a trailing action widget.
class PremiumSectionTitle extends StatelessWidget {
  const PremiumSectionTitle({required this.label, super.key, this.trailing});

  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: textTheme.headlineSmall?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

// ─── State widgets ────────────────────────────────────────────────────────────

/// A card shown while data is loading. Adapts its indicator to [accentColor].
class PremiumLoadingCard extends StatelessWidget {
  const PremiumLoadingCard({super.key, this.accentColor});

  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = accentColor ?? Theme.of(context).colorScheme.primary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Center(child: CircularProgressIndicator(color: effectiveColor)),
      ),
    );
  }
}

/// A card shown when an error occurred.
class PremiumErrorCard extends StatelessWidget {
  const PremiumErrorCard({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: colorScheme.error),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: colorScheme.onSurface),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A general-purpose empty-state card.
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
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final effectiveColor = accentColor ?? colorScheme.primary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: effectiveColor, size: 28),
            const SizedBox(height: AppSpacing.lg),
            Text(
              title,
              style: textTheme.titleLarge?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              body,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
            if (action != null) ...[
              const SizedBox(height: AppSpacing.lg),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Date switcher panel ──────────────────────────────────────────────────────

/// A date-navigation panel shared by Prayer, Dhikr, Reading, and Kaza screens.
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
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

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
                  style: textTheme.titleLarge?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  sublabel,
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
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
