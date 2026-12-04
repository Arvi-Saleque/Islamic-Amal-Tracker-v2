import 'package:flutter/material.dart';
import '../../../../core/database/app_database.dart';
import '../../utils/dua_l10n_helper.dart';
import '../../utils/dua_search_helper.dart';
import '../models/dua_book_hierarchy.dart';

class DuaHierarchyAdapter {
  DuaHierarchyAdapter._();

  /// Group title of entries with no category; the screen shows it in the
  /// app language.
  static const otherGroupTitle = 'Other';

  static List<DuaBook> buildBookshelf({
    required List<DuaEntry> allEntries,
    required List<DuaCategory> allCategories,
    List<DuaUserState> userStates = const [],
  }) {
    final categoryMap = {for (final c in allCategories) c.id: c};
    final categoryNameMap = {for (final c in allCategories) c.id: c.nameEn};
    final favoriteDuaIds = userStates
        .where((s) => s.isFavorite)
        .map((s) => s.duaId)
        .toSet();

    // Helper to filter entries for a specific book id
    List<DuaEntry> getEntriesForBook(String bookId) {
      if (bookId == '__collection_saved__') {
        return allEntries
            .where((entry) => favoriteDuaIds.contains(entry.id))
            .toList();
      }
      return allEntries.where((entry) {
        final catName = categoryNameMap[entry.categoryId] ?? '';
        return DuaSearchHelper.matchesVirtualFilter(
          entry: entry,
          categoryName: catName,
          virtualFilterId: bookId,
        );
      }).toList();
    }

    // Helper to group entries by their database category or internal JSON category
    List<DuaIndexGroup> groupEntriesByCategory(
      List<DuaEntry> entries,
      String bookId,
    ) {
      if (bookId == '__collection_quranic__' ||
          bookId == '__collection_quranic_message__' ||
          bookId == '__collection_saved__') {
        final grouped = <String, List<DuaEntry>>{};
        for (final entry in entries) {
          String catName = otherGroupTitle;
          final metadata = DuaL10nHelper.metadataOf(entry);

          if (metadata['category_bn'] != null &&
              metadata['category_bn'].toString().isNotEmpty) {
            catName = metadata['category_bn'].toString();
          } else if (metadata['category'] != null &&
              metadata['category'].toString().isNotEmpty) {
            catName = metadata['category'].toString();
          }

          grouped.putIfAbsent(catName, () => []).add(entry);
        }

        final groups = <DuaIndexGroup>[];
        for (final entry in grouped.entries) {
          groups.add(
            DuaIndexGroup(
              id: 'group_${entry.key}',
              title: entry.key,
              subtitle: '',
              icon: Icons.menu_book_rounded,
              entries: entry.value,
              category: null,
            ),
          );
        }
        groups.sort((a, b) => a.title.compareTo(b.title));
        return groups;
      }

      final grouped = <String, List<DuaEntry>>{};
      for (final entry in entries) {
        grouped.putIfAbsent(entry.categoryId, () => []).add(entry);
      }

      final groups = <DuaIndexGroup>[];
      for (final entry in grouped.entries) {
        final categoryId = entry.key;
        final cat = categoryMap[categoryId];
        final catName = cat?.nameEn ?? 'Other Duas';
        final catDesc = cat?.descriptionEn ?? '';
        final catIcon = Icons.folder_open_rounded;

        groups.add(
          DuaIndexGroup(
            id: categoryId,
            title: catName,
            subtitle: catDesc,
            icon: catIcon,
            entries: entry.value,
            category: cat,
          ),
        );
      }
      return groups;
    }

    DuaBook createBook({
      required String id,
      required String Function(BuildContext) titleBuilder,
      required String Function(BuildContext) subtitleBuilder,
      required IconData icon,
    }) {
      final entries = getEntriesForBook(id);
      final groups = groupEntriesByCategory(entries, id);
      return DuaBook(
        id: id,
        titleBuilder: titleBuilder,
        subtitleBuilder: subtitleBuilder,
        icon: icon,
        totalDuas: entries.length,
        groups: groups,
      );
    }

    return [
      createBook(
        id: '__collection_saved__',
        titleBuilder: DuaL10nHelper.collectionSavedDuas,
        subtitleBuilder: DuaL10nHelper.collectionSavedDuasDesc,
        icon: Icons.favorite_rounded,
      ),
      createBook(
        id: '__collection_quranic__',
        titleBuilder: DuaL10nHelper.collectionQuranicNew,
        subtitleBuilder: DuaL10nHelper.collectionQuranicNewDesc,
        icon: Icons.menu_book_rounded,
      ),
      createBook(
        id: '__collection_quranic_message__',
        titleBuilder: DuaL10nHelper.collectionQuranicMessage,
        subtitleBuilder: DuaL10nHelper.collectionQuranicMessageDesc,
        icon: Icons.auto_awesome,
      ),
      createBook(
        id: '__collection_masnun__',
        titleBuilder: DuaL10nHelper.collectionMasnunDua,
        subtitleBuilder: DuaL10nHelper.collectionMasnunDuaDesc,
        icon: Icons.auto_awesome_mosaic_rounded,
      ),
    ];
  }
}
