import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_tokens.dart';

class DuaOasisHeader extends StatelessWidget {
  const DuaOasisHeader({
    required this.title,
    required this.subtitle,
    super.key,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentHour = DateTime.now().hour;

    // Determine the time-of-day phase
    final TimePhase phase;
    if (currentHour >= 5 && currentHour < 12) {
      phase = TimePhase.morning;
    } else if (currentHour >= 12 && currentHour < 17) {
      phase = TimePhase.afternoon;
    } else if (currentHour >= 17 && currentHour < 19) {
      phase = TimePhase.evening;
    } else {
      phase = TimePhase.night;
    }

    // Configure theme-specific icons and accent colors for the phase
    final IconData phaseIcon;
    final Color accentColor;

    switch (phase) {
      case TimePhase.morning:
        phaseIcon = Icons.wb_sunny_rounded;
        accentColor = const Color(0xFFFF9800);
        break;
      case TimePhase.afternoon:
        phaseIcon = Icons.self_improvement_rounded;
        accentColor = const Color(0xFF009688);
        break;
      case TimePhase.evening:
        phaseIcon = Icons.nights_stay_rounded;
        accentColor = const Color(0xFF7E57C2);
        break;
      case TimePhase.night:
        phaseIcon = Icons.star_rounded;
        accentColor = tokens.dua;
        break;
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // 1. Light cream/gold gradient background lerped with dynamic accent color
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tokens.cardBackground,
                      Color.lerp(tokens.cardBackground, accentColor, 0.06)!,
                    ],
                  ),
                ),
              ),
            ),

            // 2. Subtle Islamic geometric background pattern overlay
            Positioned(
              top: 0,
              bottom: 0,
              right: 0,
              width: 180,
              child: Opacity(
                opacity: isDark ? 0.08 : 0.15,
                child: ShaderMask(
                  shaderCallback: (rect) {
                    return LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        Colors.transparent,
                        accentColor.withValues(alpha: 0.1),
                        accentColor,
                      ],
                      stops: const [0.0, 0.4, 1.0],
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

            // 3. Main Row Content matching layout of other screen headers
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.lg + 2,
              ),
              child: Row(
                children: [
                  // Dynamic Time of Day Icon on the left
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(phaseIcon, color: accentColor, size: 32),
                  ),
                  const SizedBox(width: AppSpacing.md + 2),

                  // Text content in the center
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: textTheme.headlineMedium?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w900,
                            fontSize: 26,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          subtitle,
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            height: 1.3,
                          ),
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
    );
  }
}

enum TimePhase { morning, afternoon, evening, night }
