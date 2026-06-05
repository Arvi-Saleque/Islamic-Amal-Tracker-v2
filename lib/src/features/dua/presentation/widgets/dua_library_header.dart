import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_tokens.dart';

/// A premium header card for the Dua Library screen, decorated with an
/// Islamic geometric pattern overlay and styled with localized branding.
class DuaLibraryHeader extends StatelessWidget {
  const DuaLibraryHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isBn = Localizations.localeOf(context).languageCode == 'bn';
    final accent = tokens.dua;

    final title = isBn ? 'দুআ লাইব্রেরি' : 'Dua Library';
    final subtitle = isBn
        ? 'ইসলামিক দুআ গ্রন্থ এবং অধ্যায় সমূহ ব্রাউজ করুন।'
        : 'Browse Islamic supplication books and chapters.';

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
            // 1. Light cream/gold gradient background lerped with static accent color
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tokens.cardBackground,
                      Color.lerp(tokens.cardBackground, accent, 0.06)!,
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
                        accent.withValues(alpha: 0.1),
                        accent,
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
                  // Book Icon on the left representing Dua/Library
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.menu_book_rounded,
                      color: accent,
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
