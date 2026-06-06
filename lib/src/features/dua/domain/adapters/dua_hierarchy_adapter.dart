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

    // Helper to group entries by their database category
    List<DuaIndexGroup> groupEntriesByCategory(List<DuaEntry> entries) {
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
        final catIcon =
            Icons.folder_open_rounded; // Or map from cat.iconKey if needed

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
      final groups = groupEntriesByCategory(entries);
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
        id: '__collection_morning_evening__',
        titleBuilder: DuaL10nHelper.collectionMorningEvening,
        subtitleBuilder: DuaL10nHelper.collectionMorningEveningDesc,
        icon: Icons.wb_sunny_rounded,
      ),
      createBook(
        id: '__collection_ahmadullah__',
        titleBuilder: DuaL10nHelper.collectionAhmadullah,
        subtitleBuilder: DuaL10nHelper.collectionAhmadullahDesc,
        icon: Icons.verified_user_rounded,
      ),
      createBook(
        id: '__collection_other_authors__',
        titleBuilder: DuaL10nHelper.collectionOtherAuthors,
        subtitleBuilder: DuaL10nHelper.collectionOtherAuthorsDesc,
        icon: Icons.book_rounded,
      ),
      createBook(
        id: '__collection_life_moments__',
        titleBuilder: DuaL10nHelper.collectionLifeMoments,
        subtitleBuilder: DuaL10nHelper.collectionLifeMomentsDesc,
        icon: Icons.self_improvement_rounded,
      ),
      createBook(
        id: '__collection_quranic__',
        titleBuilder: DuaL10nHelper.collectionQuranicNew,
        subtitleBuilder: DuaL10nHelper.collectionQuranicNewDesc,
        icon: Icons.menu_book_rounded,
      ),
      createBook(
        id: '__collection_hisnul_muslim__',
        titleBuilder: DuaL10nHelper.collectionHisnulMuslim,
        subtitleBuilder: DuaL10nHelper.collectionHisnulMuslimDesc,
        icon: Icons.shield_rounded,
      ),
      createBook(
        id: '__collection_protection__',
        titleBuilder: DuaL10nHelper.collectionProtection,
        subtitleBuilder: DuaL10nHelper.collectionProtectionDesc,
        icon: Icons.gpp_good_rounded,
      ),
      createBook(
        id: '__collection_forgiveness__',
        titleBuilder: DuaL10nHelper.collectionForgiveness,
        subtitleBuilder: DuaL10nHelper.collectionForgivenessDesc,
        icon: Icons.auto_awesome_rounded,
      ),
    ];
  }
}
