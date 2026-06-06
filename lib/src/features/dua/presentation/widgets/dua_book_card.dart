import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../domain/models/dua_book_hierarchy.dart';

/// A badge displaying progress / saved count within a book.
class DuaBookProgressBadge extends StatelessWidget {
  const DuaBookProgressBadge({
    required this.favoriteCount,
    required this.accentColor,
    super.key,
  });

  final int favoriteCount;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    if (favoriteCount == 0) return const SizedBox.shrink();

    final tokens = context.tokens;
    final isBn = Localizations.localeOf(context).languageCode == 'bn';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: tokens.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: tokens.warning.withValues(alpha: 0.2),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.favorite_rounded, color: tokens.warning, size: 10),
          const SizedBox(width: 4),
          Text(
            isBn ? '$favoriteCount টি প্রিয়' : '$favoriteCount Saved',
            style: TextStyle(
              color: tokens.warning,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

/// A premium vertical book-style card representing a collection of Duas.
class DuaBookCard extends StatelessWidget {
  const DuaBookCard({
    required this.book,
    required this.userStates,
    required this.onTap,
    required this.accentColor,
    super.key,
  });

  final DuaBook book;
  final List<DuaUserState> userStates;
  final VoidCallback onTap;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isBn = Localizations.localeOf(context).languageCode == 'bn';

    final title = book.getTitle(context);
    final subtitle = book.getSubtitle(context);

    // Calculate favorites inside this book as our progress/read count
    final bookDuaIds = book.groups
        .expand((g) => g.entries.map((e) => e.id))
        .toSet();
    final favoriteCount = userStates
        .where((s) => bookDuaIds.contains(s.duaId) && s.isFavorite)
        .length;

    return Container(
      height: 215, // Fixed height for vertical grid layout consistency
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tokens.borderColor),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            // Subtle gradient cover overlay
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      accentColor.withValues(alpha: 0.02),
                      tokens.cardBackground,
                    ],
                  ),
                ),
              ),
            ),

            // Faint Islamic pattern background inside the card
            Positioned(
              top: 0,
              right: 0,
              width: 100,
              height: 100,
              child: Opacity(
                opacity: isDark ? 0.02 : 0.04,
                child: Image.asset(
                  'assets/images/home/cover.webp',
                  fit: BoxFit.cover,
                  alignment: Alignment.topRight,
                ),
              ),
            ),

            // Left book spine decor
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 6,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [accentColor, _darken(accentColor, 0.2)],
                  ),
                ),
              ),
            ),

            // Tap gesture detector and contents
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  HapticFeedback.mediumImpact();
                  onTap();
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    18,
                    16,
                    16,
                    14,
                  ), // Offset start to clear 6px spine
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top Row: Styled Icon and Dua Count Badge
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              book.icon,
                              color: accentColor,
                              size: 20,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? tokens.cardBackgroundSoft
                                  : accentColor.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: accentColor.withValues(alpha: 0.12),
                              ),
                            ),
                            child: Text(
                              isBn
                                  ? '${book.totalDuas} টি দুআ'
                                  : '${book.totalDuas} Duas',
                              style: TextStyle(
                                color: isDark
                                    ? tokens.textSecondary
                                    : accentColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Title & Description
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Expanded(
                              child: Text(
                                subtitle,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: tokens.textSecondary,
                                  fontSize: 11,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Bottom Row: Optional Progress / Favorite count & Arrow indicator
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: DuaBookProgressBadge(
                                favoriteCount: favoriteCount,
                                accentColor: accentColor,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 11,
                            color: tokens.textSecondary.withValues(alpha: 0.4),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Utility to darken a color
Color _darken(Color color, [double amount = .1]) {
  assert(amount >= 0 && amount <= 1);
  final hsl = HSLColor.fromColor(color);
  final hslDark = hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0));
  return hslDark.toColor();
}
