import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/sync/application/phase6_manual_push_controller.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'providers/selected_dua_filter_controller.dart';
import 'providers/dua_books_provider.dart';
import 'widgets/dua_library_body.dart';
import 'dua_book_index_screen.dart';
import 'widgets/dua_search_field.dart';
import '../utils/dua_l10n_helper.dart';
import 'widgets/dua_library_header.dart';
import 'widgets/dua_book_grid.dart';

class DuaScreen extends ConsumerStatefulWidget {
  const DuaScreen({super.key});

  @override
  ConsumerState<DuaScreen> createState() => _DuaScreenState();
}

class _DuaScreenState extends ConsumerState<DuaScreen> {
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
    final categories = ref.watch(duaCategoriesProvider);
    final entries = ref.watch(duaEntriesProvider);
    final states = ref.watch(duaStatesProvider);
    final reminders = ref.watch(duaReminderRulesProvider);
    final booksAsync = ref.watch(duaBooksProvider);
    final selectedFilter = ref.watch(selectedDuaFilterProvider);

    final tokens = context.tokens;

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await ref.read(syncRunPullOnceProvider)();
            ref.invalidate(duaCategoriesProvider);
            ref.invalidate(duaEntriesProvider);
            ref.invalidate(duaStatesProvider);
            ref.invalidate(duaReminderRulesProvider);
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // 1. Top Core Area: Header and Global Search
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    tokens.pagePadding,
                    tokens.pagePadding,
                    tokens.pagePadding,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Standard Core Screen Header
                      const DuaLibraryHeader(),
                      const SizedBox(height: AppSpacing.lg),
                      DuaSearchField(controller: _searchController),
                      if (_query.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.sm),
                        _buildEmotionalChips(context, tokens),
                      ],
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ),
                ),
              ),

              // 2. Bookshelf Landing Area (Visible ONLY when search is empty)
              if (_query.isEmpty) ...[
                // Bookshelf Section Header
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      tokens.pagePadding,
                      tokens.pagePadding,
                      tokens.pagePadding,
                      AppSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          DuaL10nHelper.libraryTitle(context),
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w900,
                                fontSize: 19,
                              ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          DuaL10nHelper.librarySubtitle(context),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: tokens.textSecondary,
                                fontSize: 12.5,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Bookshelf Grid (responsive and scrolls cleanly)
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
                  sliver: DuaBookGrid(
                    books: booksAsync.value ?? const [],
                    userStates: states.value ?? const [],
                    isLoading: booksAsync.isLoading,
                    onBookTap: (book) {
                      HapticFeedback.mediumImpact();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => DuaBookIndexScreen(book: book),
                        ),
                      );
                    },
                  ),
                ),
              ],

              // 3. Search Results
              if (_query.isNotEmpty)
                if (categories.isLoading ||
                    entries.isLoading ||
                    states.isLoading)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(tokens.pagePadding),
                      child: PremiumLoadingCard(accentColor: tokens.dua),
                    ),
                  )
                else if (categories.hasError ||
                    entries.hasError ||
                    states.hasError)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(tokens.pagePadding),
                      child: PremiumErrorCard(
                        message:
                            categories.error?.toString() ??
                            entries.error?.toString() ??
                            states.error?.toString() ??
                            'Error',
                      ),
                    ),
                  )
                else
                  DuaLibraryBody(
                    categories: categories.value ?? const [],
                    entries: entries.value ?? const [],
                    states: states.value ?? const [],
                    reminders: reminders.value ?? const [],
                    selectedFilter: selectedFilter,
                    virtualFilterId: null,
                    query: _query,
                    onCategoryFilterSelected: (filterId) {
                      ref
                          .read(selectedDuaFilterProvider.notifier)
                          .select(filterId);
                    },
                    onClearSearch: () {
                      _searchController.clear();
                    },
                  ),

              // Bottom padding
              const SliverToBoxAdapter(child: SizedBox(height: 96)),
            ],
          ),
        ),
      ),
    );
  }

  /// Builds the action chips to trigger quick emotional search queries
  Widget _buildEmotionalChips(BuildContext context, AppThemeTokens tokens) {
    return SizedBox(
      height: 32,
      child: ListView(
        scrollDirection: Axis.horizontal,
        shrinkWrap: true,
        children: [
          for (final chip in DuaL10nHelper.emotionalChips(context)) ...[
            ActionChip(
              avatar: Icon(chip.$3, size: 14, color: tokens.dua),
              label: Text(
                chip.$1,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              backgroundColor: tokens.cardBackground,
              side: BorderSide(color: tokens.borderColor),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(tokens.pillRadius),
              ),
              onPressed: () {
                HapticFeedback.lightImpact();
                _searchController.text = chip.$2;
              },
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}
