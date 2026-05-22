import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'providers/selected_dua_filter_controller.dart';
import 'widgets/dua_library_body.dart';
import 'widgets/dua_need_chips.dart';
import 'widgets/dua_collection_section.dart';
import 'widgets/dua_search_field.dart';
import '../utils/dua_l10n_helper.dart';
import 'widgets/dua_oasis_header.dart';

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

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(duaCategoriesProvider);
    final entries = ref.watch(duaEntriesProvider);
    final states = ref.watch(duaStatesProvider);
    final reminders = ref.watch(duaReminderRulesProvider);
    final selectedFilter = ref.watch(selectedDuaFilterProvider);

    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return PremiumPageScaffold(
      padding: EdgeInsets.zero, // Padding handled inside slivers
      child: CustomScrollView(
        slivers: [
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
                  DuaOasisHeader(title: l10n.dua, subtitle: l10n.duaSubtitle),
                  const SizedBox(height: AppSpacing.lg),
                  DuaSearchField(controller: _searchController),
                  if (_query.isEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      height: 32,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        shrinkWrap: true,
                        children: [
                          for (final chip in DuaL10nHelper.emotionalChips(
                            context,
                          )) ...[
                            ActionChip(
                              avatar: Icon(
                                chip.$3,
                                size: 14,
                                color: tokens.dua,
                              ),
                              label: Text(
                                chip.$1,
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(
                                      color: tokens.textSecondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                              backgroundColor: tokens.cardBackground,
                              side: BorderSide(color: tokens.borderColor),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  tokens.pillRadius,
                                ),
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
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: DuaNeedChips(
              selectedNeedId: _virtualFilterId,
              onNeedSelected: _onVirtualFilterSelected,
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),

          SliverToBoxAdapter(
            child: DuaCollectionSection(
              selectedCollectionId: _virtualFilterId,
              onCollectionSelected: _onVirtualFilterSelected,
              entries: entries.whenOrNull(data: (v) => v) ?? const [],
              states: states.whenOrNull(data: (v) => v) ?? const [],
              reminders: reminders.whenOrNull(data: (v) => v) ?? const [],
              categories: categories.whenOrNull(data: (v) => v) ?? const [],
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),

          categories.when(
            data: (categoryList) => entries.when(
              data: (entryList) => states.when(
                data: (stateList) => DuaLibraryBody(
                  categories: categoryList,
                  entries: entryList,
                  states: stateList,
                  reminders:
                      reminders.whenOrNull(data: (value) => value) ??
                      const <ReminderRule>[],
                  selectedFilter: selectedFilter,
                  virtualFilterId: _virtualFilterId,
                  query: _query,
                  onCategoryFilterSelected: (filterId) {
                    ref
                        .read(selectedDuaFilterProvider.notifier)
                        .select(filterId);
                  },
                  onClearSearch: () {
                    _searchController.clear();
                    _onVirtualFilterSelected(null);
                  },
                ),
                error: (error, _) => SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(tokens.pagePadding),
                    child: PremiumErrorCard(message: error.toString()),
                  ),
                ),
                loading: () => SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(tokens.pagePadding),
                    child: PremiumLoadingCard(accentColor: tokens.dua),
                  ),
                ),
              ),
              error: (error, _) => SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(tokens.pagePadding),
                  child: PremiumErrorCard(message: error.toString()),
                ),
              ),
              loading: () => SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(tokens.pagePadding),
                  child: PremiumLoadingCard(accentColor: tokens.dua),
                ),
              ),
            ),
            error: (error, _) => SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(tokens.pagePadding),
                child: PremiumErrorCard(message: error.toString()),
              ),
            ),
            loading: () => SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(tokens.pagePadding),
                child: PremiumLoadingCard(accentColor: tokens.dua),
              ),
            ),
          ),

          // Bottom padding
          const SliverToBoxAdapter(child: SizedBox(height: 96)),
        ],
      ),
    );
  }
}
