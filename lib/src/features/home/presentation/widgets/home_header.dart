import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../profile/presentation/providers/profile_display_provider.dart';
import '../providers/home_date_provider.dart';

class HomeHeader extends ConsumerWidget {
  const HomeHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final now = ref.watch(minuteTickerProvider);
    final hour = now.hour;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isBangla = Localizations.localeOf(context).languageCode == 'bn';
    final l10n = AppLocalizations.of(context);

    final dateData = ref.watch(homeDateProvider);

    final gregorianDate = '${now.day} ${dateData.gregorianMonthName}';
    final banglaDate = dateData.bengaliBanglaFull;
    final hijriEnglishDate = dateData.hijriEnglishFull;
    final weekdayName = dateData.gregorianDayName;

    final dateString = isBangla
        ? '${dateData.bengaliFull.split(', ').last} - $banglaDate - ${dateData.hijriFull}'
        : '$gregorianDate - ${dateData.banglaCalEnglish} - $hijriEnglishDate';

    final weekdayString = isBangla ? dateData.banglaWeekday : weekdayName;

    final String greetingPrefix = switch (hour) {
      >= 5 && < 12 => '${l10n.homeGreetingMorning},',
      >= 12 && < 17 => '${l10n.homeGreetingAfternoon},',
      >= 17 && < 21 => '${l10n.homeGreetingEvening},',
      _ => '${l10n.homeGreetingNight},',
    };

    final greetingTitle = l10n.homeGreeting;
    final displayName =
        ref.watch(profileDisplayNameProvider) ?? l10n.homeDefaultDisplayName;

    final String motivationText = switch (hour) {
      >= 5 && < 12 => l10n.homeSubtitleMorning,
      >= 12 && < 17 => l10n.homeSubtitleAfternoon,
      >= 17 && < 21 => l10n.homeSubtitleEvening,
      _ => l10n.homeSubtitleNight,
    };

    return Container(
      height: 240,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: context.lightShadows([
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ]),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Background warm gradient
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    tokens.homeHeaderBackground,
                    tokens.homeHeaderBackground.withValues(alpha: 0.85),
                  ],
                ),
              ),
            ),

            // Mosque background image blending softly
            Positioned(
              top: 0,
              bottom: 0,
              right: -10,
              width: 260,
              child: Opacity(
                opacity: isDark ? 0.28 : 0.85,
                child: ShaderMask(
                  shaderCallback: (rect) {
                    return LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        tokens.homeHeaderBackground.withValues(alpha: 0),
                        tokens.homeHeaderBackground.withValues(alpha: 0.1),
                        tokens.homeHeaderBackground.withValues(alpha: 0.8),
                        tokens.homeHeaderBackground,
                      ],
                      stops: const [0.0, 0.2, 0.6, 1.0],
                    ).createShader(rect);
                  },
                  blendMode: BlendMode.dstIn,
                  child: Image.asset(
                    'assets/images/home/cover.webp',
                    fit: BoxFit.cover,
                    alignment: Alignment.centerRight,
                  ),
                ),
              ),
            ),

            // Top overlay to ensure soft gold blending
            if (!isDark)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        tokens.homeHeaderBackground.withValues(alpha: 0.95),
                        tokens.homeHeaderBackground.withValues(alpha: 0.7),
                        tokens.homeHeaderBackground.withValues(alpha: 0.0),
                      ],
                      stops: const [0.35, 0.6, 1.0],
                    ),
                  ),
                ),
              ),

            // Main layout content
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top buttons (Menu and Notification)
                  const Spacer(),
                  // Greeting & Blessing text
                  Text(
                    greetingTitle,
                    style: textTheme.bodyLarge?.copyWith(
                      color: tokens.primaryAccent,
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    greetingPrefix,
                    style: textTheme.titleMedium?.copyWith(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    displayName,
                    style: textTheme.headlineMedium?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 28,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    motivationText,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textMuted,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    dateString,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    weekdayString,
                    style: textTheme.labelSmall?.copyWith(
                      color: tokens.primaryAccent,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
            // Settings in one tap from Today (UX audit P2, 2026-12-14);
            // before, it was only inside the "আরও" sheet.
            Positioned(
              top: AppSpacing.xs,
              right: AppSpacing.xs,
              child: IconButton(
                tooltip: l10n.settings,
                icon: Icon(
                  Icons.settings_outlined,
                  color: tokens.textSecondary,
                ),
                onPressed: () => context.go('/settings'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
