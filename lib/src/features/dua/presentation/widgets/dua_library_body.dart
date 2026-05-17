import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../providers/selected_dua_filter_controller.dart';
import 'dua_card.dart';
import 'dua_category_filters.dart';
import 'dua_summary_card.dart';

class DuaLibraryBody extends ConsumerWidget {
  const DuaLibraryBody({
    required this.categories,
    required this.entries,
    required this.states,
    required this.reminders,
    required this.selectedFilter,
    required this.query,
    required this.onClearSearch,
    super.key,
  });

  final List<DuaCategory> categories;
  final List<DuaEntry> entries;
  final List<DuaUserState> states;
  final List<ReminderRule> reminders;
  final String? selectedFilter;
  final String query;
  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statesByDuaId = {for (final state in states) state.duaId: state};
    final remindersByDuaId = {
      for (final reminder in reminders) reminder.targetId: reminder,
    };
    final favoriteCount = states.where((state) => state.isFavorite).length;
    final filteredEntries = _filteredEntries(
      entries: entries,
      statesByDuaId: statesByDuaId,
      selectedFilter: selectedFilter,
      query: query,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DuaSummaryCard(
          totalCount: entries.length,
          favoriteCount: favoriteCount,
          visibleCount: filteredEntries.length,
        ),
        const SizedBox(height: AppSpacing.lg),
        DuaCategoryFilters(
          categories: categories,
          selectedFilter: selectedFilter,
          favoriteCount: favoriteCount,
          onSelected: (filterId) =>
              ref.read(selectedDuaFilterProvider.notifier).select(filterId),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (filteredEntries.isEmpty)
          PremiumEmptyState(
            icon: Icons.search_off_rounded,
            title: AppLocalizations.of(context).noDuasFound,
            body: '',
            accentColor: context.tokens.dua,
            action: OutlinedButton.icon(
              onPressed: onClearSearch,
              icon: const Icon(Icons.close_rounded),
              label: Text(AppLocalizations.of(context).clearSearch),
            ),
          )
        else
          for (final entry in filteredEntries) ...[
            DuaCard(
              entry: entry,
              category: _findCategory(categories, entry.categoryId),
              state: statesByDuaId[entry.id],
              reminder: remindersByDuaId[entry.id],
            ),
            const SizedBox(height: AppSpacing.md),
          ],
      ],
    );
  }
}

List<DuaEntry> _filteredEntries({
  required List<DuaEntry> entries,
  required Map<String, DuaUserState> statesByDuaId,
  required String? selectedFilter,
  required String query,
}) {
  return entries.where((entry) {
    if (selectedFilter == favoriteDuaFilterId) {
      final isFavorite = statesByDuaId[entry.id]?.isFavorite ?? false;
      if (!isFavorite) {
        return false;
      }
    } else if (selectedFilter != null && entry.categoryId != selectedFilter) {
      return false;
    }

    if (query.isEmpty) {
      return true;
    }

    return entry.title.toLowerCase().contains(query) ||
        entry.englishMeaning.toLowerCase().contains(query) ||
        (entry.transliteration?.toLowerCase().contains(query) ?? false) ||
        entry.sourceReference.toLowerCase().contains(query);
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
