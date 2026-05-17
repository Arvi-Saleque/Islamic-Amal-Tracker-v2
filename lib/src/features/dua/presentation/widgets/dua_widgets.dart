part of '../dua_screen.dart';

class _DuaSearchField extends StatelessWidget {
  const _DuaSearchField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PremiumSearchField(
      controller: controller,
      hintText: l10n.duaSearchHint,
      clearTooltip: l10n.clearSearch,
    );
  }
}

class _DuaLibraryBody extends ConsumerWidget {
  const _DuaLibraryBody({
    required this.categories,
    required this.entries,
    required this.states,
    required this.reminders,
    required this.selectedFilter,
    required this.query,
    required this.onClearSearch,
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
        _DuaSummaryCard(
          totalCount: entries.length,
          favoriteCount: favoriteCount,
          visibleCount: filteredEntries.length,
        ),
        const SizedBox(height: AppSpacing.lg),
        _DuaCategoryFilters(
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
            _DuaCard(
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

class _DuaSummaryCard extends StatelessWidget {
  const _DuaSummaryCard({
    required this.totalCount,
    required this.favoriteCount,
    required this.visibleCount,
  });

  final int totalCount;
  final int favoriteCount;
  final int visibleCount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return PremiumCard(
      accent: tokens.dua,
      glow: true,
      child: Stack(
        children: [
          PositionedDirectional(
            top: -20,
            end: -10,
            child: Icon(
              Icons.volunteer_activism_rounded,
              size: AppIconSizes.hero,
              color: tokens.dua.withValues(alpha: 0.06),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  PremiumRoundBadge(
                    icon: Icons.auto_stories_rounded,
                    color: tokens.dua,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      l10n.duaLibrary,
                      style: textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Text(
                    '$visibleCount',
                    style: textTheme.headlineSmall?.copyWith(
                      color: tokens.dua,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  PremiumMetricChip(
                    icon: Icons.menu_book_rounded,
                    label: l10n.duasAvailable,
                    value: '$totalCount',
                    color: tokens.dua,
                  ),
                  PremiumMetricChip(
                    icon: Icons.favorite_rounded,
                    label: l10n.savedDuas,
                    value: '$favoriteCount',
                    color: tokens.dua,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DuaCategoryFilters extends StatelessWidget {
  const _DuaCategoryFilters({
    required this.categories,
    required this.selectedFilter,
    required this.favoriteCount,
    required this.onSelected,
  });

  final List<DuaCategory> categories;
  final String? selectedFilter;
  final int favoriteCount;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          PremiumCategoryChip(
            label: l10n.allDuas,
            icon: Icons.apps_rounded,
            selected: selectedFilter == null,
            accent: tokens.dua,
            onSelected: (_) => onSelected(null),
          ),
          const SizedBox(width: AppSpacing.sm),
          PremiumCategoryChip(
            label: l10n.favoriteDuas,
            icon: Icons.favorite_rounded,
            selected: selectedFilter == _favoriteFilterId,
            accent: tokens.dua,
            onSelected: favoriteCount > 0
                ? (_) => onSelected(_favoriteFilterId)
                : null,
          ),
          const SizedBox(width: AppSpacing.sm),
          for (final category in categories) ...[
            PremiumCategoryChip(
              label: category.name,
              icon: _iconForKey(category.iconKey),
              selected: selectedFilter == category.id,
              accent: tokens.dua,
              onSelected: (_) => onSelected(category.id),
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}

class _DuaCard extends ConsumerWidget {
  const _DuaCard({
    required this.entry,
    required this.category,
    required this.state,
    required this.reminder,
  });

  final DuaEntry entry;
  final DuaCategory? category;
  final DuaUserState? state;
  final ReminderRule? reminder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final isFavorite = state?.isFavorite ?? false;

    return PremiumCard(
      accent: tokens.dua,
      onTap: () =>
          _showDuaDetailSheet(context, entry, category, state, reminder),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PremiumRoundBadge(
                icon: _iconForKey(category?.iconKey ?? 'menu_book'),
                color: tokens.dua,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title,
                      style: textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      category?.name ?? l10n.dua,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (reminder?.isEnabled ?? false) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.notifications_active_outlined,
                            size: AppIconSizes.sm,
                            color: tokens.dua,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Flexible(
                            child: Text(
                              reminderSummary(context, reminder),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall?.copyWith(
                                color: tokens.dua,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.addDuaToDailyAmal,
                onPressed: () => _addDuaToDailyAmal(context, ref, entry),
                icon: Icon(Icons.playlist_add_check_rounded, color: tokens.dua),
              ),
              IconButton(
                tooltip: l10n.reminder,
                onPressed: () =>
                    _showDuaReminderSheet(context, entry, reminder),
                icon: Icon(
                  reminder?.isEnabled ?? false
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_none_rounded,
                  color: tokens.dua,
                ),
              ),
              IconButton(
                tooltip: isFavorite ? l10n.removeFavorite : l10n.favorite,
                onPressed: () => ref
                    .read(duaRepositoryProvider)
                    .setFavorite(duaId: entry.id, isFavorite: !isFavorite),
                icon: Icon(
                  isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: tokens.dua,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            entry.arabicText,
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
            style: textTheme.headlineSmall?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w700,
              height: AppLineHeights.relaxed,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            entry.englishMeaning,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: AppLineHeights.normal,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              PremiumMetricChip(
                icon: Icons.verified_outlined,
                label: l10n.source,
                value: entry.sourceReference,
                accent: tokens.dua,
              ),
              const Spacer(),
              Icon(
                Icons.chevron_right_rounded,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

IconData _iconForKey(String iconKey) {
  return switch (iconKey) {
    'auto_awesome' => Icons.auto_awesome_rounded,
    'brightness_3' => Icons.brightness_3_rounded,
    'school' => Icons.school_outlined,
    'menu_book' => Icons.menu_book_rounded,
    _ => Icons.volunteer_activism_rounded,
  };
}
