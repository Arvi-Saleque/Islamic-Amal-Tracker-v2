import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../profile/presentation/providers/profile_display_provider.dart';
import '../../../reminders/presentation/providers/reminders_providers.dart';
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
    final activeRemindersCount = ref.watch(activeRemindersCountProvider);

    final gregorianDate = '${now.day} ${dateData.gregorianMonthName} ${now.year}';
    final banglaDate = dateData.bengaliBanglaFull;
    final hijriEnglishDate = dateData.hijriEnglishFull;
    final weekdayName = dateData.gregorianDayName;

    final dateString = isBangla
        ? '${dateData.bengaliFull.split(', ').last} - $banglaDate - ${dateData.hijriFull}'
        : '$gregorianDate - $banglaDate - $hijriEnglishDate';

    final weekdayString = isBangla ? dateData.banglaWeekday : weekdayName;

    final String greetingPrefix = switch (hour) {
      >= 5 && < 12 => '${l10n.homeGreetingMorning},',
      >= 12 && < 17 => '${l10n.homeGreetingAfternoon},',
      >= 17 && < 21 => '${l10n.homeGreetingEvening},',
      _ => '${l10n.homeGreetingNight},',
    };

    final greetingTitle = l10n.homeGreeting;
    final displayName = ref.watch(profileDisplayNameProvider) ?? l10n.homeDefaultDisplayName;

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
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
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
                        Colors.transparent,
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
                  Row(
                    children: [
                      _HeaderIcon(
                        icon: Icons.menu_rounded,
                        onTap: () {},
                      ),
                      const Spacer(),
                      _HeaderIcon(
                        icon: Icons.notifications_none_outlined,
                        badgeCount: activeRemindersCount,
                        onTap: () {},
                      ),
                    ],
                  ),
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
                      fontWeight: FontWeight.w500,
                      fontSize: 16,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    displayName,
                    style: textTheme.headlineMedium?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 28,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    motivationText,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textMuted,
                      fontWeight: FontWeight.w500,
                      fontSize: 11.5,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    dateString,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w700,
                      fontSize: 11.5,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    weekdayString,
                    style: textTheme.labelSmall?.copyWith(
                      color: tokens.primaryAccent,
                      fontWeight: FontWeight.w800,
                      fontSize: 10.5,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  const _HeaderIcon({
    required this.icon,
    this.badgeCount,
    required this.onTap,
  });

  final IconData icon;
  final int? badgeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: tokens.elevatedCardBackground,
          shape: const CircleBorder(),
          elevation: isDark ? 0 : 2,
          shadowColor: tokens.shadowColor.withValues(alpha: 0.08),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              child: Icon(
                icon,
                color: tokens.textPrimary,
                size: 20,
              ),
            ),
          ),
        ),
        if (badgeCount != null && badgeCount! > 0)
          Positioned(
            top: -2,
            right: -2,
            child: Container(
              padding: const EdgeInsets.all(3.5),
              decoration: BoxDecoration(
                color: tokens.primaryAccent,
                shape: BoxShape.circle,
              ),
              constraints: const BoxConstraints(
                minWidth: 16,
                minHeight: 16,
              ),
              alignment: Alignment.center,
              child: Text(
                '$badgeCount',
                style: TextStyle(
                  color: tokens.textInverse,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w800,
                  height: 1.0,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
