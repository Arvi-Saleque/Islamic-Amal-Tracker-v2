import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../core/utils/prayer_name_localizer.dart';
import '../../../../shared/widgets/cards/premium_card.dart';
import '../../../../shared/widgets/indicators/premium_round_icon_badge.dart';
import '../../../home/presentation/models/home_dashboard_data.dart';
import '../../../home/presentation/providers/home_dashboard_provider.dart';

class CurrentPrayerWindowCard extends ConsumerWidget {
  const CurrentPrayerWindowCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(homePrayerHeroProvider);
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);

    if (state.status == HomePrayerHeroStatus.loading) {
      return Container(
        height: 140,
        decoration: BoxDecoration(
          color: tokens.cardBackground,
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          border: Border.all(color: tokens.borderColor),
        ),
        child: Center(
          child: CircularProgressIndicator(
            color: tokens.prayer,
            strokeWidth: 3,
          ),
        ),
      );
    }

    if (state.status != HomePrayerHeroStatus.ready && 
        state.status != HomePrayerHeroStatus.noMoreToday &&
        state.status != HomePrayerHeroStatus.notConfigured) {
      // Return a safe spacer or let the main screen state handler manage setup/error states.
      return const SizedBox.shrink();
    }

    final currentWindow = state.currentWindowType;
    final nextWindow = state.nextWindowType;
    final scheduledTime = state.nextPrayerTime;
    final currentRange = state.currentPrayerRange ?? '';

    final isAllCompleted = state.status == HomePrayerHeroStatus.noMoreToday;

    return PremiumCard(
      accent: tokens.prayer,
      glow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (state.isOfflineCache) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: tokens.cardBackgroundSoft,
                          borderRadius: BorderRadius.circular(tokens.cardRadius / 2),
                          border: Border.all(
                            color: tokens.borderColor,
                            width: 0.5,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.cloud_off_outlined,
                              color: tokens.textSecondary,
                              size: 12,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              l10n.homePrayerTimesOfflineSaved,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: tokens.textSecondary,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    Text(
                      isAllCompleted 
                          ? l10n.homeNextPrayer.toUpperCase()
                          : l10n.prayerNow.toUpperCase(),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: tokens.textMuted,
                        letterSpacing: 1.0,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (isAllCompleted) ...[
                      Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline_rounded,
                            color: tokens.success,
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            l10n.homeAllPrayersCompleted,
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ] else if (currentWindow != null) ...[
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              PrayerNameLocalizer.localizeWindowType(context, currentWindow),
                              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w900,
                                height: 1.1,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.stars_rounded,
                            color: tokens.prayer,
                            size: 18,
                          ),
                        ],
                      ),
                      if (currentRange.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          currentRange,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: tokens.prayer,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              PremiumRoundIconBadge(
                icon: isAllCompleted ? Icons.check_circle_rounded : Icons.schedule_rounded,
                accent: tokens.prayer,
                size: AppIconSizes.badge,
              ),
            ],
          ),
          if (!isAllCompleted && nextWindow != null && scheduledTime != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: tokens.cardBackgroundSoft,
                borderRadius: BorderRadius.circular(tokens.cardRadius - 4),
                border: Border.all(color: tokens.borderColor),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.hourglass_bottom_rounded,
                    color: tokens.textSecondary,
                    size: 20,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.prayerNextIn(PrayerNameLocalizer.localizeWindowType(context, nextWindow)),
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: tokens.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppTimeFormatter.formatCountdown(l10n, scheduledTime),
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
