import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../sheets/manage_daily_amal_categories_sheet.dart';

class DailyAmalScreenHeader extends ConsumerWidget {
  const DailyAmalScreenHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
            // 1. Light cream/gold gradient background
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tokens.cardBackground,
                      Color.lerp(
                        tokens.cardBackground,
                        tokens.amalAccent,
                        0.06,
                      )!,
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
                        tokens.amalAccent.withValues(alpha: 0.1),
                        tokens.amalAccent,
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

            // 3. Main Row Content
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.lg + 2,
              ),
              child: Row(
                children: [
                  // Icon on the left
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: tokens.amalAccent.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.checklist_rounded,
                      color: tokens.amalAccent,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md + 2),

                  // Text content in the center
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.amal,
                          style: textTheme.headlineMedium?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w900,
                            fontSize: 26,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          l10n.amalSubtitle,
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

                  // Settings/Tune button on the right
                  GestureDetector(
                    onTap: () => showManageDailyAmalCategoriesSheet(context),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: isDark
                            ? tokens.cardBackgroundSoft
                            : tokens.cardBackground,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: tokens.shadowColor.withValues(
                              alpha: isDark ? 0.15 : 0.06,
                            ),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                        border: Border.all(
                          color: tokens.amalAccent.withValues(alpha: 0.15),
                          width: 1.0,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.tune_rounded,
                        color: tokens.amalAccent,
                        size: 20,
                      ),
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
