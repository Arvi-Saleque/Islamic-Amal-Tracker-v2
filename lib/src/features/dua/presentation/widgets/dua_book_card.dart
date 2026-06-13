import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../domain/models/dua_book_hierarchy.dart';
import '../../utils/dua_l10n_helper.dart';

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
            DuaL10nHelper.savedCount(context, favoriteCount),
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
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.borderColor),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: isDark ? 0.26 : 0.12),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      accentColor.withValues(alpha: isDark ? 0.2 : 0.26),
                      tokens.cardBackground,
                      accentColor.withValues(alpha: isDark ? 0.14 : 0.2),
                    ],
                    stops: const [0, 0.55, 1],
                  ),
                ),
              ),
            ),

            Positioned(
              top: 12,
              right: -24,
              width: 140,
              height: 220,
              child: Opacity(
                opacity: isDark ? 0.03 : 0.08,
                child: Image.asset(
                  'assets/images/home/cover.webp',
                  fit: BoxFit.cover,
                  alignment: Alignment.topRight,
                ),
              ),
            ),

            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 22,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      _darken(accentColor, 0.32),
                      accentColor,
                      accentColor.withValues(alpha: 0.58),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 22,
              top: 0,
              bottom: 0,
              width: 1,
              child: ColoredBox(
                color: tokens.cardBackground.withValues(alpha: 0.65),
              ),
            ),
            Positioned(
              right: 0,
              top: 12,
              bottom: 12,
              width: 10,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(8),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      tokens.cardBackground.withValues(alpha: 0.24),
                      tokens.cardBackground.withValues(alpha: 0.86),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              right: 4,
              top: 34,
              bottom: 34,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(
                  8,
                  (_) => Container(
                    width: 4,
                    height: 1,
                    color: tokens.textSecondary.withValues(alpha: 0.14),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 22,
              top: 0,
              bottom: 0,
              width: 36,
              child: DecoratedBox(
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
                  padding: const EdgeInsets.fromLTRB(34, 18, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: tokens.cardBackground.withValues(
                                alpha: isDark ? 0.2 : 0.55,
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: accentColor.withValues(alpha: 0.18),
                              ),
                            ),
                            child: Icon(
                              book.icon,
                              color: accentColor,
                              size: 21,
                            ),
                          ),
                          Flexible(
                            child: Container(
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
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  DuaL10nHelper.duaCount(context, book.totalDuas),
                                  style: TextStyle(
                                    color: isDark
                                        ? tokens.textSecondary
                                        : accentColor,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 9.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),

                      Text(
                        title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 16.5,
                          height: 1.12,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: 44,
                        height: 2,
                        decoration: BoxDecoration(
                          color: accentColor,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        subtitle,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: tokens.textSecondary,
                          fontSize: 10.5,
                          height: 1.28,
                        ),
                      ),
                      const Spacer(),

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
