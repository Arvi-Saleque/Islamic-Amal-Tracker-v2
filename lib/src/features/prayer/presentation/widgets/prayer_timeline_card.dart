import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../core/utils/prayer_name_localizer.dart';
import '../../../../shared/widgets/cards/premium_card.dart';
import '../../../../shared/widgets/indicators/premium_round_icon_badge.dart';
import '../../data/prayer_time_models.dart';
import '../../data/prayer_time_service.dart';
import '../../domain/prayer_window_resolver.dart';
import '../../../home/presentation/providers/home_date_provider.dart';

class PrayerTimelineCard extends ConsumerWidget {
  const PrayerTimelineCard({
    required this.times,
    super.key,
  });

  final DailyPrayerTimes times;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    final tomorrow = times.date.add(const Duration(days: 1));
    final tomorrowTimesAsync = ref.watch(prayerTimesProvider(tomorrow));
    final DailyPrayerTimes? tomorrowTimes = tomorrowTimesAsync.value;

    const resolver = PrayerWindowResolver();
    final windows = resolver.resolveWindows(times, tomorrowTimes);

    // Watch minute ticker to get current time for highlighting the active window
    final now = ref.watch(minuteTickerProvider);

    return PremiumCard(
      accent: tokens.prayer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PremiumRoundIconBadge(
                icon: Icons.alt_route_rounded,
                accent: tokens.prayer,
                size: AppIconSizes.badge,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.prayerForbiddenTimesTitle,
                      style: textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.prayerSubtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: windows.length,
            separatorBuilder: (context, index) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, index) {
              final w = windows[index];
              final isCurrent = !now.isBefore(w.startTime) && now.isBefore(w.endTime);

              return _TimelineItemRow(
                window: w,
                isCurrent: isCurrent,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TimelineItemRow extends StatelessWidget {
  const _TimelineItemRow({
    required this.window,
    required this.isCurrent,
  });

  final PrayerWindow window;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final localeCode = Localizations.localeOf(context).languageCode;

    final name = PrayerNameLocalizer.localizeWindowType(context, window.type);
    final rangeStr = AppTimeFormatter.formatRange(window.startTime, window.endTime, localeCode);

    Color activeColor = tokens.prayer;
    IconData icon = Icons.circle_outlined;

    if (window.isForbidden) {
      activeColor = tokens.dangerColor;
      icon = Icons.block_flipped;
    } else if (!window.isFard) {
      activeColor = tokens.warningColor;
      icon = Icons.auto_awesome_rounded;
    } else {
      activeColor = tokens.prayer;
      icon = _iconForFard(window.type);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        color: isCurrent 
            ? activeColor.withValues(alpha: 0.08) 
            : Colors.transparent,
        borderRadius: BorderRadius.circular(tokens.cardRadius - 4),
        border: Border.all(
          color: isCurrent 
              ? activeColor.withValues(alpha: 0.35) 
              : Colors.transparent,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          // Middle circle/status indicator
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: isCurrent 
                  ? activeColor.withValues(alpha: 0.15) 
                  : tokens.cardBackgroundSoft,
              shape: BoxShape.circle,
              border: Border.all(
                color: isCurrent ? activeColor : tokens.borderColor,
                width: 1.5,
              ),
            ),
            child: Center(
              child: Icon(
                icon,
                color: isCurrent ? activeColor : tokens.textSecondary,
                size: 14,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          // Name and Label
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name,
                      style: textTheme.bodyLarge?.copyWith(
                        color: isCurrent ? tokens.textPrimary : tokens.textSecondary,
                        fontWeight: isCurrent ? FontWeight.w900 : FontWeight.w600,
                      ),
                    ),
                    if (isCurrent) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: activeColor.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          window.isForbidden 
                              ? AppLocalizations.of(context).prayerForbiddenTimesTitle.toUpperCase()
                              : (window.isFard 
                                  ? AppLocalizations.of(context).fard.toUpperCase() 
                                  : AppLocalizations.of(context).presetCategoryNaflPrayer.toUpperCase()),
                          style: textTheme.labelSmall?.copyWith(
                            color: activeColor,
                            fontSize: 7.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  rangeStr,
                  style: textTheme.bodySmall?.copyWith(
                    color: isCurrent ? activeColor : tokens.textMuted,
                    fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconForFard(PrayerWindowType type) {
    return switch (type) {
      PrayerWindowType.fajr => Icons.wb_twilight_rounded,
      PrayerWindowType.dhuhr => Icons.wb_sunny_outlined,
      PrayerWindowType.asr => Icons.brightness_6_outlined,
      PrayerWindowType.maghrib => Icons.nights_stay_outlined,
      PrayerWindowType.isha => Icons.dark_mode_outlined,
      _ => Icons.schedule_rounded,
    };
  }
}
