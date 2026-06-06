import 'package:flutter/material.dart';
import '../../../core/theme/app_theme_tokens.dart';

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
  });

  final String newLabel;
  final String presetLabel;
  final VoidCallback onNewTap;
  final VoidCallback onPresetTap;
  final IconData newIcon;
  final IconData presetIcon;
  final String? title;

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
              style: textTheme.titleMedium?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ] else
            const SizedBox(height: AppSpacing.xl),
          // Option 1: Add new completely
          _buildOptionRow(
            context,
            icon: newIcon,
            label: newLabel,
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
    required VoidCallback onTap,
  }) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(tokens.cardRadius),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.lg,
        ),
        child: Row(
          children: [
            Icon(icon, color: tokens.textPrimary, size: 24),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Text(
                label,
                style: textTheme.titleMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ),
          ],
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
  IconData newIcon = Icons.add_rounded,
  IconData presetIcon = Icons.auto_awesome_rounded,
  String? title,
}) {
  return showModalBottomSheet<void>(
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
    ),
  );
}
