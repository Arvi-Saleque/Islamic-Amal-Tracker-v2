import 'dart:async';

import 'package:islamic_amal_tracker_v2/core/sync/application/app_sync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../domain/models/dua_book_hierarchy.dart';
import 'providers/selected_dua_filter_controller.dart';
import 'providers/dua_books_provider.dart';
import 'widgets/dua_library_body.dart';
import 'dua_book_index_screen.dart';
import 'widgets/dua_search_field.dart';
import 'widgets/dua_search_scope_selector.dart';
import '../utils/dua_l10n_helper.dart';
import '../utils/dua_search_helper.dart';
import 'widgets/dua_library_header.dart';
import 'widgets/dua_book_grid.dart';
import 'widgets/dua_showcase.dart';
import '../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';

class DuaScreen extends ConsumerStatefulWidget {
  const DuaScreen({super.key});

  @override
  ConsumerState<DuaScreen> createState() => _DuaScreenState();
}

class _DuaScreenState extends ConsumerState<DuaScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  DuaSearchScope _selectedScope = DuaSearchScope.smart;
  Timer? _debounceTimer;
  bool _didAutoOpenBookIndexReplay = false;

  static const _quranicDuaBookId = '__collection_quranic__';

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

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _tryOpenPendingBookIndexReplay();
    });
  }

  void _openBook(DuaBook book, {bool provideHapticFeedback = true}) {
    if (provideHapticFeedback) {
      HapticFeedback.mediumImpact();
    }

    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (context) => DuaBookIndexScreen(book: book),
      ),
    );
  }

  void _tryOpenPendingBookIndexReplay() {
    if (!mounted || _didAutoOpenBookIndexReplay) return;
    if (ref.read(pendingShowcaseReplayProvider) !=
        ShowcaseTourId.duaBookIndex) {
      return;
    }

    final booksAsync = ref.read(duaBooksProvider);
    if (booksAsync.isLoading || !booksAsync.hasValue) return;

    DuaBook? quranicBook;
    for (final book in booksAsync.value ?? const <DuaBook>[]) {
      if (book.id == _quranicDuaBookId) {
        quranicBook = book;
        break;
      }
    }
    if (quranicBook == null) return;

    final currentRoute = ModalRoute.of(context);
    if (currentRoute != null && !currentRoute.isCurrent) return;

    _didAutoOpenBookIndexReplay = true;
    _openBook(quranicBook, provideHapticFeedback: false);
  }

  void _handleShowcaseStart() {
    if (!mounted) return;

    final pendingReplay = ref.read(pendingShowcaseReplayProvider);
    if (pendingReplay == ShowcaseTourId.duaBookIndex) return;

    final tourController = ref.read(showcaseTourControllerProvider);
    final config = DuaShowcase.config(context);

    if (pendingReplay == ShowcaseTourId.dua) {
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

    ref.listen(duaBooksProvider, (previous, next) {
      if (next.hasValue && !next.isLoading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _handleShowcaseStart();
          _tryOpenPendingBookIndexReplay();
        });
      }
    });

    ref.listen<ShowcaseTourId?>(pendingShowcaseReplayProvider, (_, next) {
      if (next == ShowcaseTourId.dua) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _handleShowcaseStart();
        });
      } else if (next == ShowcaseTourId.duaBookIndex) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _tryOpenPendingBookIndexReplay();
        });
      }
    });

    final tokens = context.tokens;

    return PremiumPageScaffold(
      padding: EdgeInsets.zero, // Padding handled inside slivers
      child: RefreshIndicator(
        onRefresh: () async {
          await ref.read(appSyncServiceProvider).requestSync();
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
                    DuaShowcase.buildSearchTarget(
                      context: context,
                      child: DuaSearchField(controller: _searchController),
                    ),
                    if (_query.isEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      _buildEmotionalChips(context, tokens),
                    ],
                    if (_query.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      DuaSearchScopeSelector(
                        selectedScope: _selectedScope,
                        onScopeChanged: (scope) {
                          setState(() => _selectedScope = scope);
                        },
                      ),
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
                  child: DuaShowcase.buildLibraryTarget(
                    context: context,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          DuaL10nHelper.libraryTitle(context),
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w700,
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
              ),

              // Bookshelf Grid (responsive and scrolls cleanly)
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
                sliver: DuaBookGrid(
                  books: booksAsync.value ?? const [],
                  userStates: states.value ?? const [],
                  isLoading: booksAsync.isLoading,
                  onBookTap: _openBook,
                ),
              ),
            ],

            // 3. Search Results
            if (_query.isNotEmpty)
              if (categories.isLoading || entries.isLoading || states.isLoading)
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
                  searchScope: _selectedScope,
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
                  fontWeight: FontWeight.w700,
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
