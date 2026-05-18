import 'package:flutter/material.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';

class DhikrSummaryStrip extends StatelessWidget {
  const DhikrSummaryStrip({
    required this.totalCompleted,
    required this.completedItems,
    required this.totalItems,
    required this.totalTarget,
    super.key,
  });

  final int totalCompleted;
  final int completedItems;
  final int totalItems;
  final int totalTarget;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isSmall = constraints.maxWidth < 360;

        return Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          alignment: WrapAlignment.spaceBetween,
          children: [
            _SummaryChip(
              icon: Icons.motion_photos_on_rounded,
              label: l10n.totalDhikrToday,
              value: '$totalCompleted',
              color: tokens.dhikrAccent,
              width: isSmall ? double.infinity : null,
            ),
            _SummaryChip(
              icon: Icons.check_circle_outline_rounded,
              label: l10n.completed,
              value: '$completedItems/$totalItems',
              color: tokens.success,
              width: isSmall ? double.infinity : null,
            ),
            _SummaryChip(
              icon: Icons.flag_rounded,
              label: l10n.targetCount,
              value: totalTarget == 0 ? l10n.noTarget : '$totalTarget',
              color: tokens.textSecondary,
              width: isSmall ? double.infinity : null,
            ),
          ],
        );
      },
    );
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.width,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: tokens.cardBackgroundSoft,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: tokens.borderColor.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppIconSizes.sm, color: color),
          const SizedBox(width: AppSpacing.sm),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Text(
            value,
            style: textTheme.labelMedium?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
