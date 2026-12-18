import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../dua_story_reader.dart';
import '../providers/selected_dua_filter_controller.dart';
import 'dua_card.dart';
import 'dua_empty_state.dart';
import '../../utils/dua_search_helper.dart';
import '../../utils/dua_l10n_helper.dart';
import '../../models/dua_search_models.dart';

class DuaLibraryBody extends ConsumerWidget {
  const DuaLibraryBody({
    required this.categories,
    required this.entries,
    required this.states,
    required this.reminders,
    required this.selectedFilter,
    required this.virtualFilterId,
    required this.query,
    required this.searchScope,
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
  final DuaSearchScope searchScope;
  final ValueChanged<String?> onCategoryFilterSelected;
  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final statesByDuaId = {for (final state in states) state.duaId: state};
    final remindersByDuaId = {
      for (final reminder in reminders) reminder.targetId: reminder,
    };

    final searchMatches = <String, DuaSearchMatch>{};

    final collectionEntries = entries.where((entry) {
      final category = _findCategory(categories, entry.categoryId);
      final categoryName = category != null
          ? DuaL10nHelper.localizeCategoryName(context, category)
          : '';

      if (virtualFilterId != null) {
        if (virtualFilterId == '__collection_saved__') {
          if (!(statesByDuaId[entry.id]?.isFavorite ?? false)) return false;
        } else if (virtualFilterId == '__collection_reminders__') {
          if (!(remindersByDuaId[entry.id]?.isEnabled ?? false)) return false;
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
        final qClean = query.trim().toLowerCase();
        if (qClean == 'saved' ||
            qClean == 'favorite' ||
            qClean == 'favorites' ||
            qClean == 'favourite' ||
            qClean == 'favourites' ||
            qClean == 'পছন্দ' ||
            qClean == 'পছন্দের' ||
            qClean == 'সেভ') {
          if (!(statesByDuaId[entry.id]?.isFavorite ?? false)) return false;
        } else {
          final doc = DuaSearchDocument.fromEntry(
            entry,
            categoryNameEn: category?.nameEn ?? categoryName,
            categoryNameBn: category?.nameBn,
          );
          final match = DuaSearchHelper.searchDua(
            document: doc,
            query: query,
            scope: searchScope,
          );
          if (!match.isMatch) return false;
          searchMatches[entry.id] = match;
        }
      }

      return true;
    }).toList();

    final presentCategoryIds = collectionEntries
        .map((e) => e.categoryId)
        .toSet();
    final meaningfulCategories = categories
        .where((c) => presentCategoryIds.contains(c.id))
        .toList();

    final filteredEntries = collectionEntries.where((entry) {
      if (selectedFilter != null) {
        if (selectedFilter == favoriteDuaFilterId) {
          if (!(statesByDuaId[entry.id]?.isFavorite ?? false)) return false;
        } else {
          if (entry.categoryId != selectedFilter) return false;
        }
      }
      return true;
    }).toList();

    if (query.isNotEmpty) {
      filteredEntries.sort((a, b) {
        return DuaSearchHelper.compareSearchMatches(
          a: a,
          matchA: searchMatches[a.id],
          b: b,
          matchB: searchMatches[b.id],
        );
      });
    }

    return SliverMainAxisGroup(
      slivers: [
        if (meaningfulCategories.length > 1 && query.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(
                bottom: AppSpacing.md,
                top: AppSpacing.xs,
              ),
              child: SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
                  children: [
                    ChoiceChip(
                      label: Text(DuaL10nHelper.all(context)),
                      selected: selectedFilter == null,
                      onSelected: (selected) {
                        if (selected) {
                          onCategoryFilterSelected(null);
                        }
                      },
                      selectedColor: tokens.dua.withValues(alpha: 0.15),
                      checkmarkColor: tokens.dua,
                      labelStyle: TextStyle(
                        color: selectedFilter == null
                            ? tokens.dua
                            : tokens.textSecondary,
                        fontWeight: selectedFilter == null
                            ? FontWeight.bold
                            : FontWeight.normal,
                        fontSize: 12.0,
                      ),
                      backgroundColor: tokens.cardBackground,
                      side: BorderSide(
                        color: selectedFilter == null
                            ? tokens.dua
                            : tokens.borderColor,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(tokens.pillRadius),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    for (final cat in meaningfulCategories) ...[
                      ChoiceChip(
                        label: Text(
                          DuaL10nHelper.localizeCategoryName(context, cat),
                        ),
                        selected: selectedFilter == cat.id,
                        onSelected: (selected) {
                          onCategoryFilterSelected(selected ? cat.id : null);
                        },
                        selectedColor: tokens.dua.withValues(alpha: 0.15),
                        checkmarkColor: tokens.dua,
                        labelStyle: TextStyle(
                          color: selectedFilter == cat.id
                              ? tokens.dua
                              : tokens.textSecondary,
                          fontWeight: selectedFilter == cat.id
                              ? FontWeight.bold
                              : FontWeight.normal,
                          fontSize: 12.0,
                        ),
                        backgroundColor: tokens.cardBackground,
                        side: BorderSide(
                          color: selectedFilter == cat.id
                              ? tokens.dua
                              : tokens.borderColor,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            tokens.pillRadius,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                  ],
                ),
              ),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.sm)),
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
                    searchMatch: searchMatches[entry.id],
                    // While searching, a tap opens the results one after
                    // another, starting here (the owner, 2026-12-18).
                    onTap: query.trim().isEmpty
                        ? null
                        : () => openDuaSearchStory(
                            context,
                            entries: filteredEntries,
                            index: index,
                            query: query,
                            categoryOf: (e) =>
                                _findCategory(categories, e.categoryId),
                            states: statesByDuaId,
                            reminders: remindersByDuaId,
                          ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

DuaCategory? _findCategory(List<DuaCategory> categories, String categoryId) {
  for (final category in categories) {
    if (category.id == categoryId) {
      return category;
    }
  }
  return null;
}
