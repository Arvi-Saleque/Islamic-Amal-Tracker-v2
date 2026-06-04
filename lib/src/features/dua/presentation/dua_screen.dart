import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/sync/application/phase6_manual_push_controller.dart';

import '../../../core/database/app_database.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'providers/selected_dua_filter_controller.dart';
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
  String? _virtualFilterId;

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

  void _onVirtualFilterSelected(String? id) {
    ref.read(selectedDuaFilterProvider.notifier).select(null);
    setState(() => _virtualFilterId = id);
  }

  /// Calculates how many Duas are mapped to each bookshelf book card
  int _countBookEntries({
    required String bookId,
    required List<DuaEntry> allEntries,
    required List<DuaUserState> allStates,
    required List<DuaCategory> allCategories,
    required List<ReminderRule> allReminders,
  }) {
    final statesByDuaId = {for (final s in allStates) s.duaId: s};
    final remindersByDuaId = {for (final r in allReminders) r.targetId: r};
    final categoryMap = {for (final c in allCategories) c.id: c.name};

    return allEntries.where((entry) {
      final catName = categoryMap[entry.categoryId] ?? '';
      if (bookId == '__collection_saved__') {
        return statesByDuaId[entry.id]?.isFavorite ?? false;
      } else if (bookId == '__collection_reminders__') {
        return remindersByDuaId[entry.id]?.isEnabled ?? false;
      } else if (bookId == '__collection_quranic__') {
        return DuaSearchHelper.matchesQuranicCollection(entry, catName);
      } else if (bookId == '__collection_hisnul_muslim__') {
        final src = DuaSearchHelper.normalize(entry.sourceReference);
        return src.contains('hisnul') || src.contains('hisn') || src.contains('হিসনুল');
      } else if (bookId == '__collection_protection__') {
        return DuaSearchHelper.matchesVirtualFilter(
          entry: entry,
          categoryName: catName,
          virtualFilterId: '__need_protection__',
        );
      } else if (bookId == '__collection_forgiveness__') {
        return DuaSearchHelper.matchesVirtualFilter(
          entry: entry,
          categoryName: catName,
          virtualFilterId: '__need_forgiveness__',
        );
      } else {
        return DuaSearchHelper.matchesVirtualFilter(
          entry: entry,
          categoryName: catName,
          virtualFilterId: bookId,
        );
      }
    }).length;
  }

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(duaCategoriesProvider);
    final entries = ref.watch(duaEntriesProvider);
    final states = ref.watch(duaStatesProvider);
    final reminders = ref.watch(duaReminderRulesProvider);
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
                  // Book Explorer Header when inside a bookshelf book
                  if (_virtualFilterId != null && _query.isEmpty) ...[
                    _buildBookExplorerHeader(context, tokens, isBn),
                  ] else ...[
                    // Standard Core Screen Header
                    DuaOasisHeader(title: l10n.dua, subtitle: l10n.duaSubtitle),
                    const SizedBox(height: AppSpacing.lg),
                    DuaSearchField(controller: _searchController),
                    if (_query.isEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      _buildEmotionalChips(context, tokens),
                    ],
                  ],
                  const SizedBox(height: AppSpacing.md),
                ],
              ),
            ),
          ),

          // 2. Bookshelf Landing Area (Visible ONLY when search is empty and no book is chosen)
          if (_query.isEmpty && _virtualFilterId == null)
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
                      allEntries: entries.value ?? const [],
                      allStates: states.value ?? const [],
                      allCategories: categories.value ?? const [],
                      allReminders: reminders.value ?? const [],
                      isLoading:
                          categories.isLoading ||
                          entries.isLoading ||
                          states.isLoading,
                    ),
                  ],
                ),
              ),
            ),

          // 3. Search Results or Book Explorer Content List
          if (_query.isNotEmpty || _virtualFilterId != null)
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
                virtualFilterId: _virtualFilterId,
                query: _query,
                onCategoryFilterSelected: (filterId) {
                  ref.read(selectedDuaFilterProvider.notifier).select(filterId);
                },
                onClearSearch: () {
                  _searchController.clear();
                  _onVirtualFilterSelected(null);
                },
              ),

          // Bottom padding
          const SliverToBoxAdapter(child: SizedBox(height: 96)),
        ],
      ),
    );
  }

  /// Builds a focused header panel when exploring a specific bookshelf book
  Widget _buildBookExplorerHeader(
    BuildContext context,
    AppThemeTokens tokens,
    bool isBn,
  ) {
    final spec = _books.firstWhere(
      (b) => b.id == _virtualFilterId,
      orElse: () => _books.first,
    );
    final title = spec.getTitle(context);
    final subtitle = spec.getSubtitle(context);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: tokens.textSecondary,
              size: 20,
            ),
            onPressed: () {
              HapticFeedback.lightImpact();
              _onVirtualFilterSelected(null);
            },
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(
                      spec.icon,
                      color: spec.getAccentColor(context),
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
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
    required List<DuaEntry> allEntries,
    required List<DuaUserState> allStates,
    required List<DuaCategory> allCategories,
    required List<ReminderRule> allReminders,
    required bool isLoading,
  }) {
    return Column(
      children: [
        for (final spec in _books) ...[
          _DuaBookCardWidget(
            spec: spec,
            count: _countBookEntries(
              bookId: spec.id,
              allEntries: allEntries,
              allStates: allStates,
              allCategories: allCategories,
              allReminders: allReminders,
            ),
            isLoading: isLoading,
            onTap: () {
              HapticFeedback.mediumImpact();
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => DuaBookIndexScreen(
                    bookId: spec.id,
                    bookTitle: spec.getTitle(context),
                    bookSubtitle: spec.getSubtitle(context),
                    accentColor: spec.getAccentColor(context),
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

/// Bookshelf Card Specs Model
class _DuaBookSpec {
  final String id;
  final String Function(BuildContext) getTitle;
  final String Function(BuildContext) getSubtitle;
  final IconData icon;

  const _DuaBookSpec({
    required this.id,
    required this.getTitle,
    required this.getSubtitle,
    required this.icon,
  });

  Color getAccentColor(BuildContext context) {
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
}

/// Bookshelf books specification
final _books = [
  _DuaBookSpec(
    id: '__collection_morning_evening__',
    getTitle: DuaL10nHelper.collectionMorningEvening,
    getSubtitle: DuaL10nHelper.collectionMorningEveningDesc,
    icon: Icons.wb_sunny_rounded,
  ),
  _DuaBookSpec(
    id: '__collection_ahmadullah__',
    getTitle: DuaL10nHelper.collectionAhmadullah,
    getSubtitle: DuaL10nHelper.collectionAhmadullahDesc,
    icon: Icons.verified_user_rounded,
  ),
  _DuaBookSpec(
    id: '__collection_other_authors__',
    getTitle: DuaL10nHelper.collectionOtherAuthors,
    getSubtitle: DuaL10nHelper.collectionOtherAuthorsDesc,
    icon: Icons.book_rounded,
  ),
  _DuaBookSpec(
    id: '__collection_life_moments__',
    getTitle: DuaL10nHelper.collectionLifeMoments,
    getSubtitle: DuaL10nHelper.collectionLifeMomentsDesc,
    icon: Icons.self_improvement_rounded,
  ),
  _DuaBookSpec(
    id: '__collection_quranic__',
    getTitle: DuaL10nHelper.collectionQuranicNew,
    getSubtitle: DuaL10nHelper.collectionQuranicNewDesc,
    icon: Icons.menu_book_rounded,
  ),
  _DuaBookSpec(
    id: '__collection_hisnul_muslim__',
    getTitle: DuaL10nHelper.collectionHisnulMuslim,
    getSubtitle: DuaL10nHelper.collectionHisnulMuslimDesc,
    icon: Icons.shield_rounded,
  ),
  _DuaBookSpec(
    id: '__collection_protection__',
    getTitle: DuaL10nHelper.collectionProtection,
    getSubtitle: DuaL10nHelper.collectionProtectionDesc,
    icon: Icons.gpp_good_rounded,
  ),
  _DuaBookSpec(
    id: '__collection_forgiveness__',
    getTitle: DuaL10nHelper.collectionForgiveness,
    getSubtitle: DuaL10nHelper.collectionForgivenessDesc,
    icon: Icons.auto_awesome_rounded,
  ),
];

/// Reusable books card banner widget
class _DuaBookCardWidget extends StatelessWidget {
  final _DuaBookSpec spec;
  final int count;
  final bool isLoading;
  final VoidCallback onTap;

  const _DuaBookCardWidget({
    required this.spec,
    required this.count,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isBn = Localizations.localeOf(context).languageCode == 'bn';
    final title = spec.getTitle(context);
    final subtitle = spec.getSubtitle(context);
    final accentColor = spec.getAccentColor(context);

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
                        child: Icon(spec.icon, color: accentColor, size: 26),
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
                          isLoading && count == 0
                              ? '...'
                              : (isBn ? '$count টি দুআ' : '$count Duas'),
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
