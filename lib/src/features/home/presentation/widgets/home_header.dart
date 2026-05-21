import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../providers/home_date_provider.dart';

class HomeHeader extends ConsumerWidget {
  const HomeHeader({super.key});

  String _translateHijriToArabicEnglish(String arabicHijri) {
    // Convert Arabic numerals to English digits
    const arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    const englishDigits = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    String result = arabicHijri;
    for (int i = 0; i < 10; i++) {
      result = result.replaceAll(arabicDigits[i], englishDigits[i]);
    }

    // Convert Arabic month names to English
    const arabicMonths = [
      'محرم',
      'صفر',
      'ربيع الأول',
      'ربيع الآخر',
      'جمادى الأولى',
      'جمادى الآخرة',
      'رجب',
      'شعبান', // Arabic month name fallback or misspelling checks
      'شعبان',
      'رمضان',
      'শাওয়াল', // Fallbacks if any
      'شوال',
      'ذو القعدة',
      'ذو الحجة',
    ];
    const englishMonths = [
      'Muharram',
      'Safar',
      'Rabi\' al-Awwal',
      'Rabi\' al-Thani',
      'Jumada al-Awwal',
      'Jumada al-Thani',
      'Rajab',
      'Sha\'ban',
      'Sha\'ban',
      'Ramadan',
      'Shawwal',
      'Shawwal',
      'Dhu al-Qa\'dah',
      'Dhu al-Hijjah',
    ];

    for (int i = 0; i < arabicMonths.length; i++) {
      result = result.replaceAll(arabicMonths[i], englishMonths[i]);
    }

    return result;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final hour = DateTime.now().hour;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final dateData = ref.watch(homeDateProvider);
    final now = DateTime.now();

    final gregorianDate = '${now.day} ${dateData.gregorianMonthName} ${now.year}';
    final banglaDate = dateData.bengaliBanglaFull;
    final hijriEnglishDate = _translateHijriToArabicEnglish(dateData.hijriFull);
    final weekdayName = dateData.gregorianDayName;

    final String greetingPrefix = switch (hour) {
      >= 5 && < 12 => 'Good Morning,',
      >= 12 && < 17 => 'Good Afternoon,',
      >= 17 && < 21 => 'Good Evening,',
      _ => 'Good Night,',
    };

    const String displayName = 'Talha';
    const String motivationText = 'Start your day with sincerity and peace. 💛';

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
                  colors: isDark
                      ? [
                          const Color(0xFF1E1E30),
                          const Color(0xFF151522),
                        ]
                      : [
                          const Color(0xFFFFFDF9),
                          const Color(0xFFFFF5E6),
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
                        Colors.black.withValues(alpha: 0.1),
                        Colors.black.withValues(alpha: 0.8),
                        Colors.black,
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
                        const Color(0xFFFFFDF9).withValues(alpha: 0.95),
                        const Color(0xFFFFFDF9).withValues(alpha: 0.7),
                        const Color(0xFFFFFDF9).withValues(alpha: 0.0),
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
                        badgeCount: 3,
                        onTap: () {},
                      ),
                    ],
                  ),
                  const Spacer(),
                  // Greeting & Blessing text
                  Text(
                    'السلام عليكم',
                    style: textTheme.bodyLarge?.copyWith(
                      color: const Color(0xFFE4B007),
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
                    '$gregorianDate - $banglaDate - $hijriEnglishDate',
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w700,
                      fontSize: 11.5,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    weekdayName,
                    style: textTheme.labelSmall?.copyWith(
                      color: const Color(0xFFE4B007),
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
          color: isDark ? const Color(0xFF2C2C3E) : Colors.white,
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
              decoration: const BoxDecoration(
                color: Color(0xFFE4B007),
                shape: BoxShape.circle,
              ),
              constraints: const BoxConstraints(
                minWidth: 16,
                minHeight: 16,
              ),
              alignment: Alignment.center,
              child: Text(
                '$badgeCount',
                style: const TextStyle(
                  color: Colors.white,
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
