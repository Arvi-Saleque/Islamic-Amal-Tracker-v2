import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/indicators/premium_round_icon_badge.dart';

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

    // Configure theme-specific gradients and icons for the phase
    final List<Color> gradientColors;
    final IconData phaseIcon;
    final Color accentColor;

    switch (phase) {
      case TimePhase.morning:
        gradientColors = isDark
            ? [const Color(0xFF6B431D), const Color(0xFF3B2D54)]
            : [const Color(0xFFFFE0B2), const Color(0xFFF8BBD0)];
        phaseIcon = Icons.wb_sunny_rounded;
        accentColor = const Color(0xFFFF9800);
        break;
      case TimePhase.afternoon:
        gradientColors = isDark
            ? [const Color(0xFF0F5A53), const Color(0xFF08332E)]
            : [const Color(0xFFE0F2F1), const Color(0xFFB2DFDB)];
        phaseIcon = Icons.self_improvement_rounded;
        accentColor = const Color(0xFF009688);
        break;
      case TimePhase.evening:
        gradientColors = isDark
            ? [const Color(0xFF4A148C), const Color(0xFF1A0033)]
            : [const Color(0xFFE8EAF6), const Color(0xFFF8BBD0)];
        phaseIcon = Icons.nights_stay_rounded;
        accentColor = const Color(0xFF7E57C2);
        break;
      case TimePhase.night:
        gradientColors = isDark
            ? [const Color(0xFF090D1A), const Color(0xFF1A233D)]
            : [const Color(0xFFECEFF1), const Color(0xFFCFD8DC)];
        phaseIcon = Icons.star_rounded;
        accentColor = tokens.dua;
        break;
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(tokens.panelRadius),
        border: Border.all(color: tokens.borderColor),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Background Gradient representing time of day
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: gradientColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),
          
          // Glassmorphic translucent tint layer
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.black.withValues(alpha: 0.2)
                    : Colors.white.withValues(alpha: 0.4),
              ),
            ),
          ),

          // Main Header Layout Content
          Padding(
            padding: EdgeInsets.all(tokens.cardPadding),
            child: Row(
              children: [
                PremiumRoundIconBadge(
                  icon: phaseIcon,
                  accent: accentColor,
                  size: tokens.iconBadgeSize,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.headlineSmall?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          color: tokens.textSecondary,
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
    );
  }
}

enum TimePhase {
  morning,
  afternoon,
  evening,
  night,
}
