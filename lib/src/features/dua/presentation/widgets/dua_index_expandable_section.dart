import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../utils/dua_icon_helper.dart';
import '../../utils/dua_l10n_helper.dart';
import '../../domain/adapters/dua_hierarchy_adapter.dart';
import '../../domain/models/dua_book_hierarchy.dart';
import '../../models/dua_search_models.dart';
import 'dua_book_index_showcase.dart';
import 'dua_index_dua_row.dart';

/// An expandable/collapsible book index section card.
/// Contains the category header and builds list rows for child Duas.
class DuaIndexExpandableSection extends StatelessWidget {
  const DuaIndexExpandableSection({
    required this.group,
    required this.entries,
    required this.statesByDuaId,
    required this.remindersByDuaId,
    required this.accentColor,
    required this.onDuaTap,
    this.searchQuery = '',
    this.searchMatchesByDuaId = const {},
    this.isFirstSection = false,
    this.isQuranicBook = true,
    super.key,
  });

  final DuaIndexGroup group;
  final List<DuaEntry> entries;
  final Map<String, DuaUserState> statesByDuaId;
  final Map<String, ReminderRule> remindersByDuaId;
  final Color accentColor;
  final ValueChanged<DuaEntry> onDuaTap;
  final String searchQuery;
  final Map<String, DuaSearchMatch> searchMatchesByDuaId;
  final bool isFirstSection;
  final bool isQuranicBook;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();

    final tokens = context.tokens;
    // Sort entries by sort order
    final categoryEntries = List<DuaEntry>.from(entries);
    if (searchQuery.trim().isEmpty) {
      categoryEntries.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    }

    final categoryTitle = DuaL10nHelper.localizeCategoryName(
      context,
      group.category,
      // Saved duas with no category are grouped as 'Other' (adapter).
      fallback: group.title == DuaHierarchyAdapter.otherGroupTitle
          ? AppLocalizations.of(context).other
          : group.title,
    );

    final cardWidget = Card(
      color: tokens.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: tokens.borderColor),
      ),
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: isFirstSection || searchQuery.isNotEmpty,
          iconColor: accentColor,
          collapsedIconColor: tokens.textSecondary,
          leading: Icon(
            duaIconForKey(group.category?.iconKey ?? 'menu_book'),
            color: accentColor,
            size: 20,
          ),
          title: Text(
            categoryTitle,
            style: TextStyle(
              color: tokens.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          subtitle: Text(
            DuaL10nHelper.compiledCount(context, categoryEntries.length),
            style: TextStyle(color: tokens.textSecondary, fontSize: 11),
          ),
          children: [
            const Divider(height: 1, indent: 16, endIndent: 16),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: categoryEntries.length,
              separatorBuilder: (context, index) =>
                  const Divider(height: 1, indent: 16, endIndent: 16),
              itemBuilder: (context, index) {
                final entry = categoryEntries[index];
                final state = statesByDuaId[entry.id];
                final reminder = remindersByDuaId[entry.id];
                final row = DuaIndexDuaRow(
                  entry: entry,
                  index: index,
                  categoryName: categoryTitle,
                  isFavorite: state?.isFavorite ?? false,
                  hasReminder: reminder?.isEnabled ?? false,
                  accentColor: accentColor,
                  searchQuery: searchQuery,
                  searchMatch: searchMatchesByDuaId[entry.id],
                  onTap: () => onDuaTap(entry),
                );

                if (isFirstSection && index == 0) {
                  return DuaBookIndexShowcase.buildDuaItemTarget(
                    context: context,
                    isQuranicBook: isQuranicBook,
                    child: row,
                  );
                }
                return row;
              },
            ),
            const SizedBox(height: 8),
          ],
          onExpansionChanged: (isExpanded) {
            HapticFeedback.lightImpact();
          },
        ),
      ),
    );

    if (isFirstSection) {
      return DuaBookIndexShowcase.buildExpandableSectionTarget(
        context: context,
        isQuranicBook: isQuranicBook,
        child: cardWidget,
      );
    }
    return cardWidget;
  }
}
