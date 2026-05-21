import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme_tokens.dart';

class PrayerChecklistTitle extends StatelessWidget {
  const PrayerChecklistTitle({required this.title, super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Rich premium gold color for ornaments
    final goldColor = isDark ? tokens.primaryAccent : const Color(0xFFDCA100);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Left Ornaments
            _buildOrnamentLine(goldColor, isLeft: true),
            const SizedBox(width: AppSpacing.md),

            // Text Title in Serif font style
            Text(
              title,
              style: textTheme.headlineSmall?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w900,
                fontFamily: 'serif',
                letterSpacing: 0.5,
                fontSize: 22,
              ),
            ),

            const SizedBox(width: AppSpacing.md),
            // Right Ornaments
            _buildOrnamentLine(goldColor, isLeft: false),
          ],
        ),
        const SizedBox(height: 6),
        // Book Ornament under the title
        Icon(
          Icons.menu_book_outlined,
          color: goldColor,
          size: 24,
        ),
      ],
    );
  }

  Widget _buildOrnamentLine(Color goldColor, {required bool isLeft}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!isLeft) ...[
          Icon(Icons.star_rounded, color: goldColor, size: 8),
          const SizedBox(width: 4),
        ],
        Container(
          width: 45,
          height: 1.2,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isLeft
                  ? [goldColor.withValues(alpha: 0), goldColor]
                  : [goldColor, goldColor.withValues(alpha: 0)],
            ),
          ),
        ),
        if (isLeft) ...[
          const SizedBox(width: 4),
          Icon(Icons.star_rounded, color: goldColor, size: 8),
        ],
      ],
    );
  }
}

