import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../providers/home_date_provider.dart';

/// Shows the Arabic salam, a time-based English greeting, and an optional
/// Jumuah Mubarak badge.
class HomeGreetingBanner extends ConsumerWidget {
  const HomeGreetingBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final dateData = ref.watch(homeDateProvider);
    final hour = DateTime.now().hour;

    final greeting = switch (hour) {
      < 12 => 'Good Morning',
      < 17 => 'Good Afternoon',
      _ => 'Good Evening',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Arabic salutation
        Text(
          'ٱلسَّلَامُ عَلَيْكُمْ',
          textDirection: TextDirection.rtl,
          style: textTheme.headlineMedium?.copyWith(
            color: tokens.prayerAccent,
            fontWeight: FontWeight.w900,
            height: AppLineHeights.arabic,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Icon(
              Icons.wb_sunny_outlined,
              color: tokens.warningColor,
              size: AppIconSizes.sm,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              greeting,
              style: textTheme.titleSmall?.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (dateData.isJumuah) ...[
              const SizedBox(width: AppSpacing.sm),
              _JumuahBadge(),
            ],
          ],
        ),
      ],
    );
  }
}

class _JumuahBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: tokens.successColor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: tokens.successColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, color: tokens.successColor, size: 11),
          const SizedBox(width: 3),
          Text(
            'Jumuah Mubarak',
            style: textTheme.labelSmall?.copyWith(
              color: tokens.successColor,
              fontWeight: FontWeight.w800,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}
