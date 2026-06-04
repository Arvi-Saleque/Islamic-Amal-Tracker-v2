import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/sync/application/phase6_manual_push_controller.dart';

import '../../../core/database/app_database.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'providers/selected_dua_filter_controller.dart';
import 'providers/dua_books_provider.dart';
import '../domain/models/dua_book_hierarchy.dart';
import 'widgets/dua_library_body.dart';
import 'dua_book_index_screen.dart';
import 'widgets/dua_search_field.dart';
import '../utils/dua_l10n_helper.dart';
import 'widgets/dua_oasis_header.dart';
import '../utils/dua_search_helper.dart';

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

    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final isBn = Localizations.localeOf(context).languageCode == 'bn';

    return PremiumPageScaffold(
      onRefresh: () async {
        await ref.read(syncRunPullOnceProvider)();
            ref.invalidate(duaCategoriesProvider);
            ref.invalidate(duaEntriesProvider);
            ref.invalidate(duaStatesProvider);
            ref.invalidate(duaReminderRulesProvider);
      },
      padding: EdgeInsets.zero, // Padding handled inside slivers
      child: CustomScrollView(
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
                  DuaOasisHeader(title: l10n.dua, subtitle: l10n.duaSubtitle),
                  const SizedBox(height: AppSpacing.lg),
                  DuaSearchField(controller: _searchController),
                  if (_query.isEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    _buildEmotionalChips(context, tokens),
                  ],
                  const SizedBox(height: AppSpacing.md),
                ],
              ),
            ),
          ),

          // 2. Bookshelf Landing Area (Visible ONLY when search is empty)
          if (_query.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      DuaL10nHelper.libraryTitle(context),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w900,
                        fontSize: 19,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      DuaL10nHelper.librarySubtitle(context),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md + 2),

                    // Render beautiful Bookshelf immediately without blocking
                    _buildBookshelf(
                      context: context,
                      books: booksAsync.value ?? const [],
                      isLoading: booksAsync.isLoading,
                    ),
                  ],
                ),
              ),
            ),

          // 3. Search Results
          if (_query.isNotEmpty)
            if (categories.isLoading || entries.isLoading || states.isLoading)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(tokens.pagePadding),
                  child: PremiumLoadingCard(accentColor: tokens.dua),
                ),
              )
            else if (categories.hasError || entries.hasError || states.hasError)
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
                  ref.read(selectedDuaFilterProvider.notifier).select(filterId);
                },
                onClearSearch: () {
                  _searchController.clear();
                },
              ),

          // Bottom padding
          const SliverToBoxAdapter(child: SizedBox(height: 96)),
        ],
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

  /// Renders the bookshelf cards shelf
  Widget _buildBookshelf({
    required BuildContext context,
    required List<DuaBook> books,
    required bool isLoading,
  }) {
    return Column(
      children: [
        for (final book in books) ...[
          _DuaBookCardWidget(
            book: book,
            isLoading: isLoading,
            onTap: () {
              HapticFeedback.mediumImpact();
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => DuaBookIndexScreen(book: book),
                ),
              );
            },
          ),
        ],
      ],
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

/// Reusable books card banner widget
class _DuaBookCardWidget extends StatelessWidget {
  final DuaBook book;
  final bool isLoading;
  final VoidCallback onTap;

  const _DuaBookCardWidget({
    required this.book,
    required this.isLoading,
    required this.onTap,
  });

  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isBn = Localizations.localeOf(context).languageCode == 'bn';
    final title = book.getTitle(context);
    final subtitle = book.getSubtitle(context);
    final accentColor = _getAccentColor(context, book.id);

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            // Background subtle gradient
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tokens.cardBackground,
                      Color.lerp(tokens.cardBackground, accentColor, 0.05)!,
                    ],
                  ),
                ),
              ),
            ),
            // Pattern Cover on the right
            Positioned(
              top: 0,
              bottom: 0,
              right: 0,
              width: 140,
              child: Opacity(
                opacity: isDark ? 0.04 : 0.08,
                child: Image.asset(
                  'assets/images/home/cover.webp',
                  fit: BoxFit.cover,
                  alignment: Alignment.centerRight,
                ),
              ),
            ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.lg - 2,
                  ),
                  child: Row(
                    children: [
                      // Icon Circle
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(book.icon, color: accentColor, size: 26),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      // Text Contents
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    color: tokens.textPrimary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16.5,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              subtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: tokens.textSecondary,
                                    fontSize: 12.0,
                                    height: 1.3,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      // Pill showing count of Duas
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm + 2,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? tokens.cardBackgroundSoft
                              : accentColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: accentColor.withValues(alpha: 0.15),
                            width: 1.0,
                          ),
                        ),
                        child: Text(
                          isLoading && book.totalDuas == 0
                              ? '...'
                              : (isBn ? '${book.totalDuas} টি দুআ' : '${book.totalDuas} Duas'),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: isDark
                                    ? tokens.textSecondary
                                    : accentColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
