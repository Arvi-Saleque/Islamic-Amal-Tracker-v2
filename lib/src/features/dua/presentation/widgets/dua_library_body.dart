import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../providers/selected_dua_filter_controller.dart';
import 'dua_card.dart';
import 'dua_category_filters.dart';
import 'dua_summary_card.dart';
import 'dua_empty_state.dart';
import '../../utils/dua_search_helper.dart';

class DuaLibraryBody extends ConsumerWidget {
  const DuaLibraryBody({
    required this.categories,
    required this.entries,
    required this.states,
    required this.reminders,
    required this.selectedFilter,
    required this.virtualFilterId,
    required this.query,
    required this.onCategoryFilterSelected,
    required this.onClearSearch,
    super.key,
  });

  final List<DuaCategory> categories;
  final List<DuaEntry> entries;
  final List<DuaUserState> states;
  final List<ReminderRule> reminders;
  final String? selectedFilter;
  final String? virtualFilterId;
  final String query;
  final ValueChanged<String?> onCategoryFilterSelected;
  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final statesByDuaId = {for (final state in states) state.duaId: state};
    final remindersByDuaId = {
      for (final reminder in reminders) reminder.targetId: reminder,
    };
    final favoriteCount = states.where((state) => state.isFavorite).length;

    // Calculate entries matching the active virtual collection/need + query (before category sub-filtering)
    final collectionEntries = entries.where((entry) {
      final categoryName =
          _findCategory(categories, entry.categoryId)?.name ?? '';

      if (virtualFilterId != null) {
        if (virtualFilterId == '__collection_saved__') {
          if (!(statesByDuaId[entry.id]?.isFavorite ?? false)) return false;
        } else if (virtualFilterId == '__collection_reminders__') {
          if (!(remindersByDuaId[entry.id]?.isEnabled ?? false)) return false;
        } else if (virtualFilterId == '__collection_quranic__') {
          if (!DuaSearchHelper.matchesQuranicCollection(entry, categoryName)) {
            return false;
          }
        } else if (virtualFilterId == '__collection_prophetic__') {
          if (!DuaSearchHelper.matchesPropheticCollection(
            entry,
            categoryName,
          )) {
            return false;
          }
        } else {
          final matchVirtual = DuaSearchHelper.matchesVirtualFilter(
            entry: entry,
            categoryName: categoryName,
            virtualFilterId: virtualFilterId!,
          );
          if (!matchVirtual) return false;
        }
      }

      if (query.isNotEmpty) {
        final matchesQ = DuaSearchHelper.matchesDua(
          entry: entry,
          categoryName: categoryName,
          query: query,
        );
        if (!matchesQ) return false;
      }

      return true;
    }).toList();

    // Find category IDs that actually have matching Duas under the active collection/query
    final activeCategoryIds = collectionEntries
        .map((e) => e.categoryId)
        .toSet();
    final activeCategories = categories
        .where((c) => activeCategoryIds.contains(c.id))
        .toList();
    final activeFavoriteCount = collectionEntries
        .where((e) => statesByDuaId[e.id]?.isFavorite ?? false)
        .length;

    final filteredEntries = _filteredEntries(
      categories: categories,
      entries: entries,
      statesByDuaId: statesByDuaId,
      remindersByDuaId: remindersByDuaId,
      selectedFilter: selectedFilter,
      virtualFilterId: virtualFilterId,
      query: query,
    );

    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
            child: DuaSummaryCard(
              totalCount: entries.length,
              favoriteCount: favoriteCount,
              visibleCount: filteredEntries.length,
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.lg)),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
            child: DuaCategoryFilters(
              categories: activeCategories,
              selectedFilter: selectedFilter,
              favoriteCount: activeFavoriteCount,
              onSelected: onCategoryFilterSelected,
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.lg)),
        if (filteredEntries.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
              child: DuaEmptyState(onClearSearch: onClearSearch),
            ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
            sliver: SliverList.builder(
              itemCount: filteredEntries.length,
              itemBuilder: (context, index) {
                final entry = filteredEntries[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: DuaCard(
                    entry: entry,
                    category: _findCategory(categories, entry.categoryId),
                    state: statesByDuaId[entry.id],
                    reminder: remindersByDuaId[entry.id],
                    searchQuery: query,
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

List<DuaEntry> _filteredEntries({
  required List<DuaCategory> categories,
  required List<DuaEntry> entries,
  required Map<String, DuaUserState> statesByDuaId,
  required Map<String, ReminderRule> remindersByDuaId,
  required String? selectedFilter,
  required String? virtualFilterId,
  required String query,
}) {
  return entries.where((entry) {
    if (selectedFilter != null) {
      if (selectedFilter == favoriteDuaFilterId) {
        if (!(statesByDuaId[entry.id]?.isFavorite ?? false)) return false;
      } else {
        if (entry.categoryId != selectedFilter) return false;
      }
    }

    final categoryName =
        _findCategory(categories, entry.categoryId)?.name ?? '';

    if (virtualFilterId != null) {
      if (virtualFilterId == '__collection_saved__') {
        if (!(statesByDuaId[entry.id]?.isFavorite ?? false)) return false;
      } else if (virtualFilterId == '__collection_reminders__') {
        if (!(remindersByDuaId[entry.id]?.isEnabled ?? false)) return false;
      } else if (virtualFilterId == '__collection_quranic__') {
        if (!DuaSearchHelper.matchesQuranicCollection(entry, categoryName)) {
          return false;
        }
      } else if (virtualFilterId == '__collection_prophetic__') {
        if (!DuaSearchHelper.matchesPropheticCollection(entry, categoryName)) {
          return false;
        }
      } else {
        final matchVirtual = DuaSearchHelper.matchesVirtualFilter(
          entry: entry,
          categoryName: categoryName,
          virtualFilterId: virtualFilterId,
        );
        if (!matchVirtual) return false;
      }
    }

    if (query.isNotEmpty) {
      final matchesQ = DuaSearchHelper.matchesDua(
        entry: entry,
        categoryName: categoryName,
        query: query,
      );
      if (!matchesQ) return false;
    }

    return true;
  }).toList();
}

DuaCategory? _findCategory(List<DuaCategory> categories, String categoryId) {
  for (final category in categories) {
    if (category.id == categoryId) {
      return category;
    }
  }
  return null;
}
