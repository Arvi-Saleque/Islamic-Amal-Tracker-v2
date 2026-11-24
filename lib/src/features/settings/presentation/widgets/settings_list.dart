import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/navigation/premium_bottom_nav_bar.dart';

// The settings list look (2026-11-13 redesign): a small coloured group
// label, then a rounded white group of rows split by thin lines. Each row:
// a tinted icon box, title, current state underneath, then a chip or a
// switch or a chevron. Rows are at least 64dp high.

/// A settings sub-page: a back button and a title, then [children].
///
/// Sub-pages are pushed inside the tab, so the app's bottom bar stays on
/// screen (same rule as [PremiumPageScaffold]); the list ends with room for
/// the bar so its last row can be scrolled above it.
/// Bottom room under a settings list: the bottom bar plus a little air.
const double settingsBottomBarReserve =
    kIamBottomNavHeight + kIamFabNavGap + AppSpacing.xl;

class SettingsPlainScaffold extends StatelessWidget {
  const SettingsPlainScaffold({
    required this.title,
    required this.children,
    super.key,
    this.cacheExtent,
  });

  final String title;
  final List<Widget> children;

  /// See [PremiumPageScaffold.cacheExtent] (pages with a guided tour).
  final double? cacheExtent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: SafeArea(
        bottom: false,
        child: ListView(
          cacheExtent: cacheExtent,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            settingsBottomBarReserve,
          ),
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded),
                ),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// The small coloured label above a group.
class SettingsGroupLabel extends StatelessWidget {
  const SettingsGroupLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: context.tokens.primaryAccent,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// A rounded group of rows with thin lines between them, or a padded
/// panel when [padded].
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({
    required this.children,
    this.padded = false,
    this.color,
    super.key,
  });

  final List<Widget> children;
  final bool padded;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Material(
      color: color ?? tokens.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        side: BorderSide(color: tokens.borderColor.withValues(alpha: 0.6)),
      ),
      clipBehavior: Clip.antiAlias,
      child: padded
          ? Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            )
          : Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      thickness: 1,
                      indent: AppSpacing.md + 40 + AppSpacing.md,
                      color: tokens.dividerColor.withValues(alpha: 0.6),
                    ),
                  children[i],
                ],
              ],
            ),
    );
  }
}

/// The tinted rounded square behind a row's icon.
class SettingsIconBox extends StatelessWidget {
  const SettingsIconBox({required this.icon, required this.color, super.key});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }
}

/// A row: icon, title, subtitle (the current state), then [trailing] and a
/// chevron when it opens something.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    required this.title,
    this.icon,
    this.iconColor,
    this.leading,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.chevron = true,
    super.key,
  });

  final String title;
  final IconData? icon;
  final Color? iconColor;
  final Widget? leading;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final lead =
        leading ??
        (icon == null
            ? null
            : SettingsIconBox(
                icon: icon!,
                color: iconColor ?? tokens.primaryAccent,
              ));
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              if (lead != null) ...[lead, const SizedBox(width: AppSpacing.md)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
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
              if (trailing != null) ...[
                const SizedBox(width: AppSpacing.sm),
                trailing!,
              ],
              if (chevron && onTap != null)
                Icon(Icons.chevron_right_rounded, color: tokens.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// A row with a switch: the switch turns it on and off, a tap on the rest
/// opens [onTap] (its page) when given, else toggles too.
class SettingsSwitchRow extends StatelessWidget {
  const SettingsSwitchRow({
    required this.title,
    required this.value,
    required this.onChanged,
    this.icon,
    this.iconColor,
    this.subtitle,
    this.onTap,
    super.key,
  });

  final String title;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final IconData? icon;
  final Color? iconColor;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final toggle = Switch.adaptive(
      value: value,
      activeTrackColor: context.tokens.primaryAccent,
      onChanged: onChanged,
    );
    final row = SettingsRow(
      title: title,
      icon: icon,
      iconColor: iconColor,
      subtitle: subtitle,
      chevron: false,
      trailing: Semantics(label: title, child: toggle),
      onTap: onTap ?? (onChanged == null ? null : () => onChanged!(!value)),
    );
    return onTap == null ? MergeSemantics(child: row) : row;
  }
}

/// A plain "label  value ›" line inside a padded group.
class SettingsValueLine extends StatelessWidget {
  const SettingsValueLine({
    required this.label,
    required this.value,
    required this.onTap,
    super.key,
  });

  final String label;
  final String value;

  /// Null: shown, but can't be changed right now (no chevron).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: Text(
                label,
                style: textTheme.bodyLarge?.copyWith(color: tokens.textPrimary),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 3,
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: textTheme.titleSmall?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (onTap != null)
              Icon(Icons.chevron_right_rounded, color: tokens.textMuted)
            else
              const SizedBox(width: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

/// A switch line inside a padded group ("মোটা লেখা", "উচ্চারণ দেখান").
class SettingsSwitchLine extends StatelessWidget {
  const SettingsSwitchLine({
    required this.label,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String label;
  final bool value;

  /// Null: shown, but can't be changed right now (switch greyed).
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return MergeSemantics(
      child: InkWell(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(color: tokens.textPrimary),
                ),
              ),
              Switch.adaptive(
                value: value,
                activeTrackColor: tokens.primaryAccent,
                onChanged: onChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
