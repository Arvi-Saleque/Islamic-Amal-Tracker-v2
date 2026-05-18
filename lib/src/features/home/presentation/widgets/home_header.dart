import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final hour = DateTime.now().hour;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final (greeting, subtitle) = _greetingFor(hour, l10n);

    return ClipRRect(
      borderRadius: BorderRadius.circular(tokens.panelRadius),
      child: SizedBox(
        height: 188,
        child: DecoratedBox(
          decoration: BoxDecoration(color: tokens.homeHeaderBackground),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                top: 6,
                right: -22,
                child: Opacity(
                  opacity: isDark ? 0.34 : 0.72,
                  child: Image.asset(
                    'assets/images/home/cover.webp',
                    height: 178,
                    fit: BoxFit.contain,
                    alignment: Alignment.topRight,
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        tokens.homeHeaderBackground,
                        tokens.homeHeaderBackground.withValues(
                          alpha: isDark ? 0.96 : 0.9,
                        ),
                        tokens.homeHeaderBackground.withValues(
                          alpha: isDark ? 0.78 : 0.32,
                        ),
                      ],
                      stops: const [0, 0.52, 1],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        tokens.pageBackground.withValues(
                          alpha: isDark ? 0.22 : 0,
                        ),
                        tokens.homeHeaderBackground.withValues(
                          alpha: isDark ? 0.62 : 0.36,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        _HeaderIcon(icon: Icons.menu_rounded),
                        Spacer(),
                        _HeaderIcon(icon: Icons.notifications_outlined),
                      ],
                    ),
                    const Spacer(),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 230),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.homeArabicGreeting,
                            textDirection: TextDirection.rtl,
                            style: textTheme.bodyMedium?.copyWith(
                              color: tokens.textSecondary,
                              fontWeight: FontWeight.w700,
                              height: AppLineHeights.arabic,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            greeting,
                            style: textTheme.headlineMedium?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w900,
                              height: 1.05,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            subtitle,
                            style: textTheme.bodySmall?.copyWith(
                              color: tokens.textMuted,
                              fontWeight: FontWeight.w600,
                              height: AppLineHeights.normal,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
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

class _HeaderIcon extends StatelessWidget {
  const _HeaderIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: tokens.cardBackground.withValues(alpha: 0.62),
        shape: BoxShape.circle,
        border: Border.all(color: tokens.borderColor.withValues(alpha: 0.55)),
      ),
      child: Icon(icon, color: tokens.textSecondary, size: AppIconSizes.md),
    );
  }
}
