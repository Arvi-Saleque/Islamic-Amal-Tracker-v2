import 'package:flutter/material.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../domain/models/dua_book_hierarchy.dart';
import 'dua_book_card.dart';

/// A responsive sliver grid rendering the library collections of Dua books.
class DuaBookGrid extends StatelessWidget {
  const DuaBookGrid({
    required this.books,
    required this.userStates,
    required this.isLoading,
    required this.onBookTap,
    super.key,
  });

  final List<DuaBook> books;
  final List<DuaUserState> userStates;
  final bool isLoading;
  final ValueChanged<DuaBook> onBookTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final width = MediaQuery.sizeOf(context).width;

    if (books.length == 1) {
      final book = books.first;
      return SliverToBoxAdapter(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final coverWidth = constraints.maxWidth < 220
                ? constraints.maxWidth
                : 220.0;

            return Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: coverWidth,
                height: 260,
                child: DuaBookCard(
                  book: book,
                  userStates: userStates,
                  accentColor: _getAccentColor(context, book.id),
                  onTap: () => onBookTap(book),
                ),
              ),
            );
          },
        ),
      );
    }

    // Responsive grid column count
    final crossAxisCount = width < 360 ? 1 : 2;
    final spacing = tokens.itemGap;

    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: spacing,
        crossAxisSpacing: spacing,
        mainAxisExtent: 215,
      ),
      delegate: SliverChildBuilderDelegate((context, index) {
        final book = books[index];
        final accentColor = _getAccentColor(context, book.id);
        return DuaBookCard(
          book: book,
          userStates: userStates,
          accentColor: accentColor,
          onTap: () => onBookTap(book),
        );
      }, childCount: books.length),
    );
  }
}

/// Accent color mapping for the book cards
Color _getAccentColor(BuildContext context, String id) {
  final tokens = context.tokens;
  switch (id) {
    case '__collection_morning_evening__':
      return tokens.dhikr;
    case '__collection_ahmadullah__':
      return tokens.primaryAccent;
    case '__collection_other_authors__':
      return tokens.secondaryAccent;
    case '__collection_life_moments__':
      return tokens.amal;
    case '__collection_quranic__':
      return tokens.dua;
    case '__collection_quranic_message__':
      return tokens.readingAccent;
    case '__collection_hisnul_muslim__':
      return tokens.primaryAccent;
    case '__collection_protection__':
      return tokens.reflectionAccent;
    case '__collection_forgiveness__':
      return tokens.prayer;
    case '__collection_saved__':
      return tokens.secondaryAccent;
    default:
      return tokens.dua;
  }
}
