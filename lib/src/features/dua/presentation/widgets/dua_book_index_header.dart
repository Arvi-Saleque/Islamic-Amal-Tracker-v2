import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../domain/models/dua_book_hierarchy.dart';
import '../../utils/dua_l10n_helper.dart';
import 'dua_book_index_showcase.dart';

/// A premium card header for the Dua Book Index Screen, displaying
/// details of the current book, its icon, total duas, and favorite/read count.
class DuaBookIndexHeader extends StatelessWidget {
  const DuaBookIndexHeader({
    required this.book,
    required this.favoriteCount,
    required this.accentColor,
    super.key,
  });

  final DuaBook book;
  final int favoriteCount;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final title = book.getTitle(context);
    final subtitle = book.getSubtitle(context);
    final isQuranicBook = book.id.contains('quranic');

    return DuaBookIndexShowcase.buildHeaderTarget(
      context: context,
      isQuranicBook: isQuranicBook,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: context.lightShadows([
            BoxShadow(
              color: tokens.shadowColor.withValues(alpha: isDark ? 0.2 : 0.04),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ]),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              // 1. Gradient Background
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

              // 2. Faint Islamic Pattern overlay
              Positioned(
                top: 0,
                bottom: 0,
                right: 0,
                width: 150,
                child: Opacity(
                  opacity: isDark ? 0.06 : 0.12,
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

              // 3. Header Contents
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Book Icon / Illustration & Text Title Row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(book.icon, color: accentColor, size: 28),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: tokens.textPrimary,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                subtitle,
                                style: textTheme.bodySmall?.copyWith(
                                  color: tokens.textSecondary,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Metadata Badges (Total Duas & Progress / Saved Duas count)
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            DuaL10nHelper.totalDuaCount(
                              context,
                              book.totalDuas,
                            ),
                            style: TextStyle(
                              color: accentColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        DuaBookIndexShowcase.buildFavoriteProgressTarget(
                          context: context,
                          isQuranicBook: isQuranicBook,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.warning.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.favorite_rounded,
                                  color: tokens.warning,
                                  size: 12,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  DuaL10nHelper.savedCount(
                                    context,
                                    favoriteCount,
                                  ),
                                  style: TextStyle(
                                    color: tokens.warning,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
