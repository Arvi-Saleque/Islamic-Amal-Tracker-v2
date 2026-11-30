import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';
import 'app_bottom_sheet.dart';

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
        shrinkWrap: controller == null, // Wrap content if no controller
        padding: EdgeInsets.fromLTRB(
          tokens.pagePadding,
          AppSpacing.md,
          tokens.pagePadding,
          // Room for the 3-button navigation bar when the sheet draws its
          // own panel (transparent sheet background; 0 otherwise).
          AppSpacing.xl + navBarBottomInset(context),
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
                fontWeight: FontWeight.w700,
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
