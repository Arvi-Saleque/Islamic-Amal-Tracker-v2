import 'package:flutter/material.dart';
import '../../../core/theme/app_theme_tokens.dart';
import 'app_bottom_sheet.dart';

class IamAddActionSheet extends StatelessWidget {
  const IamAddActionSheet({
    required this.newLabel,
    required this.presetLabel,
    required this.onNewTap,
    required this.onPresetTap,
    super.key,
    this.newIcon = Icons.add_rounded,
    this.presetIcon = Icons.auto_awesome_rounded,
    this.title,
    this.titleSubtitle,
    this.newSubtitle,
    this.presetSubtitle,
  });

  final String newLabel;
  final String presetLabel;
  final VoidCallback onNewTap;
  final VoidCallback onPresetTap;
  final IconData newIcon;
  final IconData presetIcon;
  final String? title;
  final String? titleSubtitle;
  final String? newSubtitle;
  final String? presetSubtitle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: tokens.bottomSheetBackground,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(tokens.panelRadius),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        tokens.pagePadding,
        AppSpacing.md,
        tokens.pagePadding,
        MediaQuery.paddingOf(context).bottom + AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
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
                fontWeight: FontWeight.w700,
              ),
            ),
            if (titleSubtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                titleSubtitle!,
                style: textTheme.bodyMedium?.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
          ] else
            const SizedBox(height: AppSpacing.xl),
          // Option 1: Add new completely
          _buildOptionRow(
            context,
            icon: newIcon,
            label: newLabel,
            subtitle: newSubtitle,
            onTap: () {
              Navigator.of(context).pop();
              onNewTap();
            },
          ),
          const SizedBox(height: AppSpacing.md),
          // Option 2: Add from preset
          _buildOptionRow(
            context,
            icon: presetIcon,
            label: presetLabel,
            subtitle: presetSubtitle,
            onTap: () {
              Navigator.of(context).pop();
              onPresetTap();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildOptionRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        child: Ink(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: tokens.cardBackgroundSoft,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(
              color: tokens.borderColor.withValues(alpha: isDark ? 1.0 : 0.4),
              width: 1.0,
            ),
            boxShadow: context.lightShadows([
              BoxShadow(
                color: tokens.shadowColor.withValues(
                  alpha: isDark ? 0.15 : 0.03,
                ),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ]),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: tokens.primaryAccent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: tokens.primaryAccent, size: 26),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 16.5,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Icon(
                Icons.chevron_right_rounded,
                color: tokens.textSecondary.withValues(alpha: 0.7),
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showIamAddActionSheet({
  required BuildContext context,
  required String newLabel,
  required String presetLabel,
  required VoidCallback onNewTap,
  required VoidCallback onPresetTap,
  IconData newIcon = Icons.edit_outlined,
  IconData presetIcon = Icons.auto_stories_outlined,
  String? title,
  String? titleSubtitle,
  String? newSubtitle,
  String? presetSubtitle,
}) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (context) => IamAddActionSheet(
      newLabel: newLabel,
      presetLabel: presetLabel,
      onNewTap: onNewTap,
      onPresetTap: onPresetTap,
      newIcon: newIcon,
      presetIcon: presetIcon,
      title: title,
      titleSubtitle: titleSubtitle,
      newSubtitle: newSubtitle,
      presetSubtitle: presetSubtitle,
    ),
  );
}
