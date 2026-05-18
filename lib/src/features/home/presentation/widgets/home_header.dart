import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import 'home_date_panel.dart';

/// Top command-center banner with cover image, greeting, and tri-date panel.
class HomeHeader extends ConsumerWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final hour = DateTime.now().hour;

    final (greeting, subtitle) = _greetingFor(hour, l10n);

    return ClipRRect(
      borderRadius: BorderRadius.circular(tokens.panelRadius),
      child: Container(
        color: tokens.homeHeaderBackground,
        child: Stack(
          children: [
            // Cover image — bottom-right pinned, partially off-screen
            Positioned(
              right: 0,
              bottom: 0,
              child: Opacity(
                opacity: 0.85,
                child: Image.asset(
                  'assets/images/home/cover.webp',
                  height: 170,
                  fit: BoxFit.contain,
                  alignment: Alignment.bottomRight,
                ),
              ),
            ),

            // Left-to-right gradient so text stays readable
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      tokens.homeHeaderBackground,
                      tokens.homeHeaderBackground.withValues(alpha: 0.92),
                      tokens.homeHeaderBackground.withValues(alpha: 0.0),
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),

            // Foreground content
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top row: notification icons
                  Row(
                    children: [
                      Icon(
                        Icons.menu_rounded,
                        color: tokens.textSecondary,
                        size: AppIconSizes.md,
                      ),
                      const Spacer(),
                      Icon(
                        Icons.notifications_outlined,
                        color: tokens.textSecondary,
                        size: AppIconSizes.md,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Arabic salutation row
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.homeArabicGreeting,
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      const Text('👋'),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),

                  // Large time-based greeting
                  Text(
                    greeting,
                    style: textTheme.headlineMedium?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w900,
                      height: 1.1,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.xs),

                  // Subtitle
                  Text(
                    subtitle,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textMuted,
                      fontStyle: FontStyle.italic,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Divider
                  Divider(height: 1, color: tokens.dividerColor),
                  const SizedBox(height: AppSpacing.md),

                  // Tri-date panel
                  const HomeDatePanel(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static (String, String) _greetingFor(int hour, AppLocalizations l10n) {
    if (hour >= 5 && hour < 12) {
      return (l10n.homeGreetingMorning, l10n.homeSubtitleMorning);
    } else if (hour >= 12 && hour < 17) {
      return (l10n.homeGreetingAfternoon, l10n.homeSubtitleAfternoon);
    } else if (hour >= 17 && hour < 21) {
      return (l10n.homeGreetingEvening, l10n.homeSubtitleEvening);
    } else {
      return (l10n.homeGreetingNight, l10n.homeSubtitleNight);
    }
  }
}
