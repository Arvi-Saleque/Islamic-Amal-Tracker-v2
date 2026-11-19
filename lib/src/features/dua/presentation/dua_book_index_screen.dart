import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'providers/selected_dua_filter_controller.dart';
import 'providers/dua_books_provider.dart';
import 'sheets/dua_detail_sheet.dart';
import '../domain/models/dua_book_hierarchy.dart';
import '../models/dua_search_models.dart';
import '../utils/dua_l10n_helper.dart';
import '../utils/dua_search_helper.dart';
import '../utils/quranic_dua_filter_helper.dart';
import 'widgets/dua_book_index_header.dart';
import 'widgets/dua_book_index_showcase.dart';
import 'widgets/dua_search_scope_selector.dart';
import 'widgets/dua_index_expandable_section.dart';
import 'widgets/quranic_dua_filter_panel.dart';

class DuaBookIndexScreen extends ConsumerStatefulWidget {
  const DuaBookIndexScreen({required this.book, super.key});

  final DuaBook book;

  @override
  ConsumerState<DuaBookIndexScreen> createState() => _DuaBookIndexScreenState();
}

class _DuaBookIndexScreenState extends ConsumerState<DuaBookIndexScreen> {
  final _searchController = TextEditingController();
  final _ayahStartController = TextEditingController();
  final _ayahEndController = TextEditingController();
  String _query = '';
  QuranicDuaContentStyle _quranicContentStyle = QuranicDuaContentStyle.category;
  int? _selectedSurahNo;
  String? _selectedQuranicCategoryKey;
  DuaSearchScope _selectedScope = DuaSearchScope.smart;
  final Map<String, DuaSearchMatch> _searchMatches = {};
  Timer? _debounceTimer;
  bool _showcaseChecked = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
      _debounceTimer = Timer(const Duration(milliseconds: 250), () {
        if (mounted) {
          setState(() => _query = _searchController.text.trim().toLowerCase());
        }
      });
    });
    _ayahStartController.addListener(_refreshFilters);
    _ayahEndController.addListener(_refreshFilters);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _handleShowcaseStart();
    });
  }

  void _handleShowcaseStart() {
    if (!mounted) return;
    final statesAsync = ref.read(duaStatesProvider);
    final remindersAsync = ref.read(duaReminderRulesProvider);
    if (statesAsync.isLoading || remindersAsync.isLoading) return;

    final pendingReplay = ref.read(pendingShowcaseReplayProvider);
    if (pendingReplay != ShowcaseTourId.duaBookIndex && _showcaseChecked) {
      return;
    }
    _showcaseChecked = true;

    final isQuranicBook = widget.book.id.contains('quranic');
    final tourController = ref.read(showcaseTourControllerProvider);
    final config = DuaBookIndexShowcase.config(
      context,
      isQuranicBook: isQuranicBook,
    );

    if (pendingReplay == ShowcaseTourId.duaBookIndex) {
      ref.read(pendingShowcaseReplayProvider.notifier).queueReplay(null);
      tourController.startTour(context, config, force: true);
    } else {
      tourController.startTourIfNeeded(context, config);
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    _ayahStartController.dispose();
    _ayahEndController.dispose();
    super.dispose();
  }

  void _refreshFilters() {
    if (mounted) setState(() {});
  }

  int? get _selectedAyahStart => int.tryParse(_ayahStartController.text.trim());

  int? get _selectedAyahEnd => int.tryParse(_ayahEndController.text.trim());

  void _clearQuranicFilters() {
    setState(() {
      _selectedSurahNo = null;
      _selectedQuranicCategoryKey = null;
      _ayahStartController.clear();
      _ayahEndController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ShowcaseTourId?>(pendingShowcaseReplayProvider, (_, next) {
      if (next == ShowcaseTourId.duaBookIndex) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _handleShowcaseStart();
        });
      }
    });

    ref.listen(duaStatesProvider, (previous, next) {
      if (next.hasValue && !next.isLoading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _handleShowcaseStart();
        });
      }
    });

    ref.listen(duaReminderRulesProvider, (previous, next) {
      if (next.hasValue && !next.isLoading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _handleShowcaseStart();
        });
      }
    });

    final statesAsync = ref.watch(duaStatesProvider);
    final remindersAsync = ref.watch(duaReminderRulesProvider);
    final booksAsync = ref.watch(duaBooksProvider);
    final activeBook =
        booksAsync.value?.firstWhere(
          (b) => b.id == widget.book.id,
          orElse: () => widget.book,
        ) ??
        widget.book;

    final tokens = context.tokens;
    final accentColor = _getAccentColor(context, activeBook.id);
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
          activeBook.getTitle(context),
          style: TextStyle(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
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
            final bookDuaIds = activeBook.groups
                .expand((g) => g.entries.map((e) => e.id))
                .toSet();
            final favoriteCount = states
                .where((s) => bookDuaIds.contains(s.duaId) && s.isFavorite)
                .length;

            final isQuranicBook =
                activeBook.id == '__collection_quranic__' ||
                activeBook.id == '__collection_quranic_message__';
            final quranicContexts = isQuranicBook
                ? QuranicDuaFilterHelper.contextsFromGroups(activeBook.groups)
                : const <QuranicDuaEntryContext>[];
            final surahOptions = QuranicDuaFilterHelper.surahOptions(
              quranicContexts,
            );
            final categoryOptions = QuranicDuaFilterHelper.categoryOptions(
              quranicContexts,
            );
            final filteredGroups = isQuranicBook
                ? _buildFilteredQuranicGroups(context, quranicContexts)
                : _buildDefaultFilteredGroups(activeBook);
            final resultCount = filteredGroups.fold<int>(
              0,
              (sum, group) => sum + group.value.length,
            );

            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // 1. Book Index Header Card
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(tokens.pagePadding),
                    child: DuaBookIndexHeader(
                      book: activeBook,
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
                        DuaBookIndexShowcase.buildSearchTarget(
                          context: context,
                          isQuranicBook: isQuranicBook,
                          child: Container(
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
                                hintText: DuaL10nHelper.searchWithinBook(
                                  context,
                                ),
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
                                          color: tokens.textSecondary
                                              .withValues(alpha: 0.7),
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
                        ),
                        const SizedBox(height: 12),
                        DuaBookIndexShowcase.buildSearchScopeTarget(
                          context: context,
                          isQuranicBook: isQuranicBook,
                          child: DuaSearchScopeSelector(
                            selectedScope: _selectedScope,
                            onScopeChanged: (scope) {
                              setState(() => _selectedScope = scope);
                            },
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (isQuranicBook && _query.isEmpty) ...[
                          QuranicDuaFilterPanel(
                            contentStyle: _quranicContentStyle,
                            surahOptions: surahOptions,
                            categoryOptions: categoryOptions,
                            selectedSurahNo: _selectedSurahNo,
                            selectedCategoryKey: _selectedQuranicCategoryKey,
                            ayahStartController: _ayahStartController,
                            ayahEndController: _ayahEndController,
                            resultCount: resultCount,
                            totalCount: quranicContexts.length,
                            accentColor: accentColor,
                            onContentStyleChanged: (style) {
                              setState(() => _quranicContentStyle = style);
                            },
                            onSurahChanged: (surahNo) {
                              setState(() {
                                _selectedSurahNo = surahNo;
                                if (surahNo == null) {
                                  _ayahStartController.clear();
                                  _ayahEndController.clear();
                                }
                              });
                            },
                            onCategoryChanged: (categoryKey) {
                              setState(
                                () => _selectedQuranicCategoryKey = categoryKey,
                              );
                            },
                            onClearFilters: _clearQuranicFilters,
                          ),
                          const SizedBox(height: 20),
                        ],

                        // Contents Header label
                        Text(
                          DuaL10nHelper.contents(context),
                          style: TextStyle(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w700,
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
                              DuaL10nHelper.noDuasMatchingSearch(context),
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
                          searchQuery: _query,
                          searchMatchesByDuaId: _searchMatches,
                          isFirstSection: index == 0,
                          isQuranicBook: isQuranicBook,
                          onDuaTap: (entry) {
                            final state = statesByDuaId[entry.id];
                            final reminder = remindersByDuaId[entry.id];
                            showDuaDetailSheet(
                              context,
                              entry,
                              group.category,
                              state,
                              reminder,
                              accentColor: accentColor,
                              searchQuery: _query,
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

  List<MapEntry<DuaIndexGroup, List<DuaEntry>>> _buildDefaultFilteredGroups(
    DuaBook book,
  ) {
    _searchMatches.clear();

    return book.groups
        .map((group) {
          final matchingEntries = group.entries.where((entry) {
            if (_query.isEmpty) return true;
            final doc = DuaSearchDocument.fromEntry(
              entry,
              categoryNameEn: group.category?.nameEn ?? group.title,
              categoryNameBn: group.category?.nameBn,
            );
            final match = DuaSearchHelper.searchDua(
              document: doc,
              query: _query,
              scope: _selectedScope,
            );
            if (match.isMatch) {
              _searchMatches[entry.id] = match;
              return true;
            }
            return false;
          }).toList();

          if (_query.isNotEmpty) {
            matchingEntries.sort((a, b) {
              return DuaSearchHelper.compareSearchMatches(
                a: a,
                matchA: _searchMatches[a.id],
                b: b,
                matchB: _searchMatches[b.id],
              );
            });
          }

          return MapEntry(group, matchingEntries);
        })
        .where((entry) => entry.value.isNotEmpty)
        .toList();
  }

  List<MapEntry<DuaIndexGroup, List<DuaEntry>>> _buildFilteredQuranicGroups(
    BuildContext context,
    List<QuranicDuaEntryContext> contexts,
  ) {
    _searchMatches.clear();

    final filtered = contexts.where((item) {
      if (!item.info.matchesSurahRange(
        selectedSurahNo: _selectedSurahNo,
        selectedAyahStart: _selectedAyahStart,
        selectedAyahEnd: _selectedAyahEnd,
      )) {
        return false;
      }

      if (_selectedQuranicCategoryKey != null &&
          item.info.categoryKey != _selectedQuranicCategoryKey) {
        return false;
      }

      if (_query.isEmpty) return true;
      final doc = DuaSearchDocument.fromEntry(
        item.entry,
        categoryNameEn: item.category?.nameEn ?? item.categoryName,
        categoryNameBn: item.category?.nameBn,
      );
      final match = DuaSearchHelper.searchDua(
        document: doc,
        query: _query,
        scope: _selectedScope,
      );
      if (match.isMatch) {
        _searchMatches[item.entry.id] = match;
        return true;
      }
      return false;
    }).toList();

    filtered.sort((a, b) {
      if (_query.isNotEmpty) {
        final matchCompare = DuaSearchHelper.compareMatchQuality(
          _searchMatches[a.entry.id],
          _searchMatches[b.entry.id],
        );
        if (matchCompare != 0) return matchCompare;
      }

      final surahCompare = (a.info.surahNo ?? 999).compareTo(
        b.info.surahNo ?? 999,
      );
      if (surahCompare != 0) return surahCompare;

      final ayahCompare = (a.info.ayahStart ?? 999).compareTo(
        b.info.ayahStart ?? 999,
      );
      if (ayahCompare != 0) return ayahCompare;

      final displayCompare = a.info.displayOrder.compareTo(b.info.displayOrder);
      if (displayCompare != 0) return displayCompare;

      return a.entry.id.compareTo(b.entry.id);
    });

    final grouped = <String, List<QuranicDuaEntryContext>>{};
    for (final item in filtered) {
      final key = _quranicContentStyle == QuranicDuaContentStyle.surah
          ? 'surah_${item.info.surahNo ?? 'unknown'}'
          : item.info.categoryKey;
      grouped.putIfAbsent(key, () => []).add(item);
    }

    final groupEntries = grouped.entries.toList();
    groupEntries.sort((a, b) {
      if (_quranicContentStyle == QuranicDuaContentStyle.surah) {
        final aNo = a.value.first.info.surahNo ?? 999;
        final bNo = b.value.first.info.surahNo ?? 999;
        return aNo.compareTo(bNo);
      }

      final aLabel = a.value.first.info.categoryLabel(context);
      final bLabel = b.value.first.info.categoryLabel(context);
      return aLabel.compareTo(bLabel);
    });

    return groupEntries.map((entry) {
      final first = entry.value.first;
      final isSurahGroup = _quranicContentStyle == QuranicDuaContentStyle.surah;
      final group = DuaIndexGroup(
        id: isSurahGroup ? entry.key : 'quranic_${first.info.categoryKey}',
        title: isSurahGroup
            ? first.info.surahLabel(context)
            : first.info.categoryLabel(context),
        icon: isSurahGroup ? Icons.menu_book_rounded : Icons.category_outlined,
        entries: entry.value.map((item) => item.entry).toList(),
        category: first.category,
      );

      return MapEntry(group, group.entries);
    }).toList();
  }
}

/// Accent color mapping for the bookshelf cards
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
      return tokens.warning;
    case '__collection_quranic__':
      return tokens.dua;
    case '__collection_quranic_message__':
      return tokens.readingAccent;
    case '__collection_masnun__':
      return tokens.dua;
    case '__collection_hisnul_muslim__':
      return tokens.primaryAccent;
    case '__collection_protection__':
      return tokens.reflectionAccent;
    case '__collection_forgiveness__':
      return tokens.warning;
    default:
      if (id.startsWith('surah_')) {
        return tokens.dua;
      }
      return tokens.dua;
  }
}
