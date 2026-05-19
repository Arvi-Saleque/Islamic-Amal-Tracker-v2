import 'package:flutter/material.dart';

import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';

class DhikrSanctuaryHeader extends StatelessWidget {
  const DhikrSanctuaryHeader({
    required this.onAddPressed,
    required this.dateSwitcher,
    super.key,
  });

  final VoidCallback onAddPressed;
  final Widget dateSwitcher;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = tokens.dhikrAccent;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.panel),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: isDark ? 0.25 : 0.12),
            tokens.cardBackground,
          ],
          stops: const [0, 0.8],
        ),
        border: Border.all(
          color: accent.withValues(alpha: isDark ? 0.2 : 0.1),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Subtle decorative shape
          Positioned(
            right: -30,
            top: -30,
            child: Icon(
              Icons.mosque_rounded,
              size: 160,
              color: accent.withValues(alpha: isDark ? 0.1 : 0.05),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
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
                          Text(
                            'سُبْحَانَ اللّٰه',
                            style: textTheme.headlineSmall?.copyWith(
                              color: accent,
                              fontFamily:
                                  'Amiri', // Assuming an Arabic font might be used, otherwise standard
                              height: AppLineHeights.arabic,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Dhikr Counter',
                            style: textTheme.headlineMedium?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Remember Allah with calm focus',
                            style: textTheme.bodyMedium?.copyWith(
                              color: tokens.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PremiumSquareIconButton(
                      icon: Icons.add_rounded,
                      tooltip: 'Add Dhikr',
                      color: accent,
                      onPressed: onAddPressed,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                dateSwitcher,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
