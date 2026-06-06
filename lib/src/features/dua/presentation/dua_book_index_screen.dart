import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'providers/selected_dua_filter_controller.dart';
import 'sheets/dua_detail_sheet.dart';
import '../domain/models/dua_book_hierarchy.dart';
import 'widgets/dua_book_index_header.dart';
import 'widgets/dua_index_expandable_section.dart';

class DuaBookIndexScreen extends ConsumerStatefulWidget {
  const DuaBookIndexScreen({required this.book, super.key});

  final DuaBook book;

  @override
  ConsumerState<DuaBookIndexScreen> createState() => _DuaBookIndexScreenState();
}

class _DuaBookIndexScreenState extends ConsumerState<DuaBookIndexScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final statesAsync = ref.watch(duaStatesProvider);
    final remindersAsync = ref.watch(duaReminderRulesProvider);

    final tokens = context.tokens;
    final accentColor = _getAccentColor(context, widget.book.id);
    final isBn = Localizations.localeOf(context).languageCode == 'bn';

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        backgroundColor: tokens.pageBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: tokens.textPrimary,
            size: 20,
          ),
          onPressed: () {
            HapticFeedback.lightImpact();
            Navigator.of(context).pop();
          },
        ),
        title: Text(
          widget.book.getTitle(context),
          style: TextStyle(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w900,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: statesAsync.when(
        data: (states) => remindersAsync.when(
          data: (reminders) {
            final statesByDuaId = {for (final s in states) s.duaId: s};
            final remindersByDuaId = {for (final r in reminders) r.targetId: r};

            // Calculate progress count (favorited Duas in this book)
            final bookDuaIds = widget.book.groups
                .expand((g) => g.entries.map((e) => e.id))
                .toSet();
            final favoriteCount = states
                .where((s) => bookDuaIds.contains(s.duaId) && s.isFavorite)
                .length;

            // Filter groups and entries based on search query
            final filteredGroups = widget.book.groups
                .map((group) {
                  final matchingEntries = group.entries.where((entry) {
                    if (_query.isEmpty) return true;
                    final titleMatch = entry.title.toLowerCase().contains(
                      _query,
                    );
                    final arabicMatch = entry.arabicText.contains(_query);
                    final transMatch = (entry.transliteration ?? '')
                        .toLowerCase()
                        .contains(_query);
                    final meaningMatch =
                        entry.englishMeaning.toLowerCase().contains(_query) ||
                        (entry.banglaMeaning ?? '').toLowerCase().contains(
                          _query,
                        );
                    return titleMatch ||
                        arabicMatch ||
                        transMatch ||
                        meaningMatch;
                  }).toList();

                  return MapEntry(group, matchingEntries);
                })
                .where((entry) => entry.value.isNotEmpty)
                .toList();

            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // 1. Book Index Header Card
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(tokens.pagePadding),
                    child: DuaBookIndexHeader(
                      book: widget.book,
                      favoriteCount: favoriteCount,
                      accentColor: accentColor,
                    ),
                  ),
                ),

                // 2. Compact Search Field
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: tokens.pagePadding,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: tokens.cardBackground,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: tokens.borderColor),
                          ),
                          child: TextField(
                            controller: _searchController,
                            style: TextStyle(
                              color: tokens.textPrimary,
                              fontSize: 14,
                            ),
                            decoration: InputDecoration(
                              hintText: isBn
                                  ? 'এই বইয়ের মধ্যে খুঁজুন...'
                                  : 'Search within this book...',
                              hintStyle: TextStyle(
                                color: tokens.textSecondary.withValues(
                                  alpha: 0.5,
                                ),
                                fontSize: 14,
                              ),
                              prefixIcon: Icon(
                                Icons.search_rounded,
                                color: tokens.textSecondary.withValues(
                                  alpha: 0.7,
                                ),
                                size: 20,
                              ),
                              suffixIcon: _query.isNotEmpty
                                  ? IconButton(
                                      icon: Icon(
                                        Icons.clear_rounded,
                                        color: tokens.textSecondary.withValues(
                                          alpha: 0.7,
                                        ),
                                        size: 18,
                                      ),
                                      onPressed: () {
                                        _searchController.clear();
                                      },
                                    )
                                  : null,
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 16,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Contents Header label
                        Text(
                          isBn ? 'সূচিপত্র' : 'Contents',
                          style: TextStyle(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),

                // 3. Filtered list empty state
                if (filteredGroups.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(tokens.pagePadding),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              color: tokens.textSecondary.withValues(
                                alpha: 0.3,
                              ),
                              size: 48,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              isBn
                                  ? 'কোনো আমল বা দুআ পাওয়া যায়নি'
                                  : 'No Duas found matching search',
                              style: TextStyle(
                                color: tokens.textSecondary,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  // 4. Expandable Sections List
                  SliverPadding(
                    padding: EdgeInsets.symmetric(
                      horizontal: tokens.pagePadding,
                    ),
                    sliver: SliverList.builder(
                      itemCount: filteredGroups.length,
                      itemBuilder: (context, index) {
                        final mapEntry = filteredGroups[index];
                        final group = mapEntry.key;
                        final entries = mapEntry.value;

                        return DuaIndexExpandableSection(
                          group: group,
                          entries: entries,
                          statesByDuaId: statesByDuaId,
                          remindersByDuaId: remindersByDuaId,
                          accentColor: accentColor,
                          onDuaTap: (entry) {
                            final state = statesByDuaId[entry.id];
                            final reminder = remindersByDuaId[entry.id];
                            showDuaDetailSheet(
                              context,
                              entry,
                              group.category,
                              state,
                              reminder,
                            );
                          },
                        );
                      },
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            );
          },
          loading: () =>
              Center(child: PremiumLoadingCard(accentColor: tokens.dua)),
          error: (err, stack) =>
              Center(child: PremiumErrorCard(message: err.toString())),
        ),
        loading: () =>
            Center(child: PremiumLoadingCard(accentColor: tokens.dua)),
        error: (err, stack) =>
            Center(child: PremiumErrorCard(message: err.toString())),
      ),
    );
  }
}

/// Accent color mapping for the bookshelf cards
Color _getAccentColor(BuildContext context, String id) {
  final tokens = context.tokens;
  switch (id) {
    case '__collection_morning_evening__':
      return tokens.warning;
    case '__collection_ahmadullah__':
      return tokens.primaryAccent;
    case '__collection_other_authors__':
      return tokens.mutedAccent;
    case '__collection_life_moments__':
      return tokens.dhikr;
    case '__collection_quranic__':
      return tokens.dua;
    case '__collection_hisnul_muslim__':
      return tokens.primaryAccent;
    case '__collection_protection__':
      return tokens.successColor;
    case '__collection_forgiveness__':
      return tokens.warning;
    case '__collection_saved__':
      return tokens.dangerColor;
    default:
      return tokens.dua;
  }
}
