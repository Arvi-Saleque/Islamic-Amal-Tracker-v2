import 'package:flutter/material.dart';
import '../../../../core/database/app_database.dart';
import '../../utils/dua_l10n_helper.dart';
import '../../utils/dua_search_helper.dart';
import '../models/dua_book_hierarchy.dart';

class DuaHierarchyAdapter {
  DuaHierarchyAdapter._();

  static List<DuaBook> buildBookshelf({
    required List<DuaEntry> allEntries,
    required List<DuaCategory> allCategories,
  }) {
    final categoryMap = {for (final c in allCategories) c.id: c};
    final categoryNameMap = {for (final c in allCategories) c.id: c.name};

    // Helper to filter entries for a specific book id
    List<DuaEntry> getEntriesForBook(String bookId) {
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
    List<DuaIndexGroup> groupEntriesByCategory(List<DuaEntry> entries, String bookId) {
      if (bookId == '__collection_quranic__' || bookId == '__collection_quranic_message__') {
        final grouped = <String, List<DuaEntry>>{};
        for (final entry in entries) {
          String catName = 'Other';
          final metadataJson = entry.metadataJson;
          if (metadataJson != null && metadataJson.isNotEmpty) {
            final matchBn = RegExp(r'"category_bn"\s*:\s*"([^"]+)"').firstMatch(metadataJson);
            if (matchBn != null) {
              catName = matchBn.group(1)!;
            } else {
              final matchEn = RegExp(r'"category"\s*:\s*"([^"]+)"').firstMatch(metadataJson);
              if (matchEn != null) {
                catName = matchEn.group(1)!;
              }
            }
          }
          grouped.putIfAbsent(catName, () => []).add(entry);
        }

        final groups = <DuaIndexGroup>[];
        for (final entry in grouped.entries) {
          groups.add(
            DuaIndexGroup(
              id: 'quranic_${entry.key}',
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
        final catName = cat?.name ?? 'Other Duas';
        final catDesc = cat?.description ?? '';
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
        id: '__collection_ahmadullah__',
        titleBuilder: DuaL10nHelper.collectionAhmadullah,
        subtitleBuilder: DuaL10nHelper.collectionAhmadullahDesc,
        icon: Icons.verified_user_rounded,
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
