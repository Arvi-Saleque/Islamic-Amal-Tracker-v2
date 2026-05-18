import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../providers/home_date_provider.dart';

/// Shows the Arabic salutation, a time-based English greeting with an
/// inspirational subtitle, and an optional Jumuah Mubarak badge.
class HomeGreetingBanner extends ConsumerWidget {
  const HomeGreetingBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final dateData = ref.watch(homeDateProvider);
    final hour = DateTime.now().hour;

    final (greeting, subtitle, icon) = _greetingFor(hour, l10n);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Arabic salutation — full-width, right-to-left
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Text(
            l10n.homeArabicGreeting,
            textDirection: TextDirection.rtl,
            style: textTheme.headlineMedium?.copyWith(
              color: tokens.prayerAccent,
              fontWeight: FontWeight.w900,
              height: AppLineHeights.arabic,
              letterSpacing: 0.5,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),

        // Time-based greeting row
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(icon, color: tokens.warningColor, size: AppIconSizes.sm),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    greeting,
                    style: textTheme.titleSmall?.copyWith(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    subtitle,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textMuted,
                      fontStyle: FontStyle.italic,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (dateData.isJumuah) ...[
              const SizedBox(width: AppSpacing.sm),
              _JumuahBadge(label: l10n.homeJumuahBadge),
            ],
          ],
        ),
      ],
    );
  }

  /// Returns (greeting title, subtitle, icon) for a given hour (0–23).
  static (String, String, IconData) _greetingFor(
    int hour,
    AppLocalizations l10n,
  ) {
    if (hour >= 5 && hour < 12) {
      return (
        l10n.homeGreetingMorning,
        l10n.homeSubtitleMorning,
        Icons.wb_sunny_outlined,
      );
    } else if (hour >= 12 && hour < 17) {
      return (
        l10n.homeGreetingAfternoon,
        l10n.homeSubtitleAfternoon,
        Icons.wb_cloudy_outlined,
      );
    } else if (hour >= 17 && hour < 21) {
      return (
        l10n.homeGreetingEvening,
        l10n.homeSubtitleEvening,
        Icons.nights_stay_outlined,
      );
    } else {
      return (
        l10n.homeGreetingNight,
        l10n.homeSubtitleNight,
        Icons.bedtime_outlined,
      );
    }
  }
}

class _JumuahBadge extends StatelessWidget {
  const _JumuahBadge({required this.label});

  final String label;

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
        color: tokens.prayerAccent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: tokens.prayerAccent.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: tokens.prayerAccent.withValues(alpha: 0.18),
            blurRadius: 8,
            spreadRadius: 0,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, color: tokens.prayerAccent, size: 11),
          const SizedBox(width: 3),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: tokens.prayerAccent,
              fontWeight: FontWeight.w800,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
