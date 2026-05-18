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

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.panel),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tokens.dhikrAccent.withValues(alpha: 0.15),
            tokens.cardBackground,
          ],
        ),
        border: Border.all(color: tokens.borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Subtle decorative shape
          Positioned(
            right: -40,
            top: -20,
            child: Icon(
              Icons.mosque_rounded,
              size: 150,
              color: tokens.dhikrAccent.withValues(alpha: 0.05),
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
                              color: tokens.dhikrAccent,
                              fontFamily: 'Amiri', // Assuming an Arabic font might be used, otherwise standard
                              height: AppLineHeights.arabic,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Dhikr Counter',
                            style: textTheme.headlineMedium?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Remember Allah with calm focus',
                            style: textTheme.bodyMedium?.copyWith(
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PremiumSquareIconButton(
                      icon: Icons.add_rounded,
                      tooltip: 'Add Dhikr',
                      color: tokens.dhikrAccent,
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
