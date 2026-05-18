import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../providers/home_dashboard_provider.dart';
import 'home_mini_progress_bar.dart';

/// Overall today progress hero card shown below the header.
class HomeHeroProgressCard extends ConsumerWidget {
  const HomeHeroProgressCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final overall = ref.watch(homeOverallProgressProvider);
    final percent = (overall * 100).round();

    return PremiumCard(
      accent: tokens.successColor,
      glow: true,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PremiumRoundIconBadge(
                icon: Icons.today_rounded,
                accent: tokens.successColor,
                size: AppIconSizes.badge,
                iconSize: AppIconSizes.md,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Today's Journey",
                      style: textTheme.titleLarge?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      'Prayer · Amal · Dhikr combined',
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _PercentBadge(percent: percent, accent: tokens.successColor),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          HomeMiniProgressBar(
            progress: overall,
            accent: tokens.successColor,
            height: 10,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            percent == 0
                ? "Let's begin — bismillah!"
                : percent == 100
                ? 'Alhamdulillah — day complete!'
                : '$percent% of today completed',
            style: textTheme.bodySmall?.copyWith(
              color: tokens.textMuted,
              fontStyle: percent == 100 ? FontStyle.italic : FontStyle.normal,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _PercentBadge extends StatelessWidget {
  const _PercentBadge({required this.percent, required this.accent});

  final int percent;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Text(
        '$percent%',
        style: textTheme.titleMedium?.copyWith(
          color: accent,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
