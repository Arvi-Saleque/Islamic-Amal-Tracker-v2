import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../providers/home_date_provider.dart';

/// Displays the three-date panel: Gregorian / Bangla / Hijri.
class HomeDatePanel extends ConsumerWidget {
  const HomeDatePanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final data = ref.watch(homeDateProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DateRow(
          icon: Icons.calendar_today_outlined,
          text: data.gregorianFull,
          accent: tokens.textMuted,
          style: _DateRowStyle.small,
        ),
        const SizedBox(height: AppSpacing.xs),
        _DateRow(
          icon: Icons.language_outlined,
          text: data.bengaliFull,
          accent: tokens.textSecondary,
          style: _DateRowStyle.medium,
        ),
        const SizedBox(height: AppSpacing.xs),
        _HijriRow(hijriFull: data.hijriFull, accent: tokens.prayerAccent),
      ],
    );
  }
}

enum _DateRowStyle { small, medium }

class _DateRow extends StatelessWidget {
  const _DateRow({
    required this.icon,
    required this.text,
    required this.accent,
    required this.style,
  });

  final IconData icon;
  final String text;
  final Color accent;
  final _DateRowStyle style;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final textStyle = switch (style) {
      _DateRowStyle.small => textTheme.bodySmall?.copyWith(color: accent),
      _DateRowStyle.medium => textTheme.bodyMedium?.copyWith(
        color: accent,
        fontWeight: FontWeight.w600,
      ),
    };

    return Row(
      children: [
        Icon(icon, size: AppIconSizes.xs, color: accent),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            text,
            style: textStyle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _HijriRow extends StatelessWidget {
  const _HijriRow({required this.hijriFull, required this.accent});

  final String hijriFull;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: accent.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.mosque_outlined, size: AppIconSizes.xs, color: accent),
          const SizedBox(width: AppSpacing.xs),
          Text(
            hijriFull,
            textDirection: TextDirection.rtl,
            style: textTheme.bodyMedium?.copyWith(
              color: accent,
              fontWeight: FontWeight.w700,
              height: AppLineHeights.arabic,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            '(tabular)',
            style: textTheme.labelSmall?.copyWith(
              color: accent.withValues(alpha: 0.6),
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }
}
