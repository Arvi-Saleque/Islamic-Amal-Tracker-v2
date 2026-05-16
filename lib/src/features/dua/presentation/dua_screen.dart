import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../reminders/data/reminder_repository.dart';
import '../../reminders/presentation/reminder_sheet.dart';
import '../data/dua_repository.dart';

const _favoriteFilterId = '__favorite_duas__';

final duaBootstrapProvider = FutureProvider<void>((ref) async {
  await ref.watch(databaseSeedProvider.future);
});

final duaCategoriesProvider = StreamProvider<List<DuaCategory>>((ref) {
  ref.watch(duaBootstrapProvider);
  return ref.watch(duaRepositoryProvider).watchCategories();
});

final duaEntriesProvider = StreamProvider<List<DuaEntry>>((ref) {
  ref.watch(duaBootstrapProvider);
  return ref.watch(duaRepositoryProvider).watchEntries();
});

final duaStatesProvider = StreamProvider<List<DuaUserState>>((ref) {
  ref.watch(duaBootstrapProvider);
  return ref.watch(duaRepositoryProvider).watchUserStates();
});

final duaReminderRulesProvider = StreamProvider<List<ReminderRule>>((ref) {
  ref.watch(duaBootstrapProvider);
  final entries =
      ref.watch(duaEntriesProvider).whenOrNull(data: (value) => value) ??
      const <DuaEntry>[];

  return ref
      .watch(reminderRepositoryProvider)
      .watchRulesForTargets(
        targetType: ReminderTargetType.duaEntry,
        targetIds: [for (final entry in entries) entry.id],
      );
});

final selectedDuaFilterProvider =
    NotifierProvider<_SelectedDuaFilterController, String?>(
      _SelectedDuaFilterController.new,
    );

class _SelectedDuaFilterController extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? filterId) {
    state = filterId;
  }
}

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
    final selectedFilter = ref.watch(selectedDuaFilterProvider);

    return Scaffold(
      backgroundColor: context.tokens.surfaceMuted,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: [
            const _DuaHeader(),
            const SizedBox(height: AppSpacing.lg),
            _DuaSearchField(controller: _searchController),
            const SizedBox(height: AppSpacing.lg),
            categories.when(
              data: (categoryList) => entries.when(
                data: (entryList) => states.when(
                  data: (stateList) => _DuaLibraryBody(
                    categories: categoryList,
                    entries: entryList,
                    states: stateList,
                    reminders:
                        reminders.whenOrNull(data: (value) => value) ??
                        const <ReminderRule>[],
                    selectedFilter: selectedFilter,
                    query: _query,
                    onClearSearch: _searchController.clear,
                  ),
                  error: (error, _) => _DuaErrorCard(message: error.toString()),
                  loading: () => const _DuaLoadingCard(),
                ),
                error: (error, _) => _DuaErrorCard(message: error.toString()),
                loading: () => const _DuaLoadingCard(),
              ),
              error: (error, _) => _DuaErrorCard(message: error.toString()),
              loading: () => const _DuaLoadingCard(),
            ),
          ],
        ),
      ),
    );
  }
}

class _DuaHeader extends StatelessWidget {
  const _DuaHeader();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 112),
      child: Stack(
        children: [
          PositionedDirectional(
            top: -8,
            end: 0,
            child: Icon(
              Icons.menu_book_rounded,
              size: 118,
              color: tokens.dua.withValues(alpha: 0.08),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tokens.dua.withValues(alpha: 0.12),
                  border: Border.all(color: tokens.dua.withValues(alpha: 0.35)),
                  boxShadow: [
                    BoxShadow(
                      color: colorScheme.shadow.withValues(alpha: 0.08),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: SizedBox(
                  width: 76,
                  height: 76,
                  child: Icon(
                    Icons.volunteer_activism_rounded,
                    color: tokens.dua,
                    size: 42,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.dua,
                      style: textTheme.displaySmall?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.duaSubtitle,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DuaSearchField extends StatelessWidget {
  const _DuaSearchField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return TextField(
      controller: controller,
      decoration: InputDecoration(
        hintText: l10n.duaSearchHint,
        prefixIcon: Icon(Icons.search_rounded, color: tokens.dua),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: l10n.clearSearch,
                onPressed: controller.clear,
                icon: const Icon(Icons.close_rounded),
              ),
        filled: true,
        fillColor: colorScheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: tokens.outlineSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: tokens.outlineSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: tokens.dua),
        ),
      ),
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
        _DuaFilterChips(
          categories: categories,
          selectedFilter: selectedFilter,
          favoriteCount: favoriteCount,
          onSelected: (filterId) =>
              ref.read(selectedDuaFilterProvider.notifier).select(filterId),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (filteredEntries.isEmpty)
          _DuaEmptyState(onClearSearch: onClearSearch)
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

    return DecoratedBox(
      decoration: _panelDecoration(context),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Stack(
          children: [
            PositionedDirectional(
              top: -20,
              end: -10,
              child: Icon(
                Icons.volunteer_activism_rounded,
                size: 112,
                color: tokens.dua.withValues(alpha: 0.06),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _RoundBadge(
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
                    _MetricChip(
                      icon: Icons.menu_book_rounded,
                      label: l10n.duasAvailable,
                      value: '$totalCount',
                      color: tokens.dua,
                    ),
                    _MetricChip(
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
      ),
    );
  }
}

class _DuaFilterChips extends StatelessWidget {
  const _DuaFilterChips({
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
          _DuaFilterChip(
            label: l10n.allDuas,
            icon: Icons.apps_rounded,
            selected: selectedFilter == null,
            onTap: () => onSelected(null),
          ),
          const SizedBox(width: AppSpacing.sm),
          _DuaFilterChip(
            label: l10n.favoriteDuas,
            icon: Icons.favorite_rounded,
            selected: selectedFilter == _favoriteFilterId,
            enabled: favoriteCount > 0,
            onTap: () => onSelected(_favoriteFilterId),
          ),
          const SizedBox(width: AppSpacing.sm),
          for (final category in categories) ...[
            _DuaFilterChip(
              label: category.name,
              icon: _iconForKey(category.iconKey),
              selected: selectedFilter == category.id,
              onTap: () => onSelected(category.id),
              color: tokens.dua,
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}

class _DuaFilterChip extends StatelessWidget {
  const _DuaFilterChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.enabled = true,
    this.color,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final effectiveColor = color ?? tokens.dua;

    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Material(
        color: selected
            ? effectiveColor.withValues(alpha: 0.14)
            : colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(
                color: selected
                    ? effectiveColor.withValues(alpha: 0.54)
                    : tokens.outlineSubtle,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  color: selected ? effectiveColor : colorScheme.onSurface,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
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

    return Material(
      color: colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: () =>
            _showDuaDetailSheet(context, entry, category, state, reminder),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: tokens.outlineSubtle),
            boxShadow: [
              BoxShadow(
                color: colorScheme.shadow.withValues(alpha: 0.06),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _RoundBadge(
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
                                size: 16,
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
                  height: 1.7,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                entry.englishMeaning,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  _SourcePill(source: entry.sourceReference),
                  const Spacer(),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DuaDetailSheet extends ConsumerStatefulWidget {
  const _DuaDetailSheet({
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
  ConsumerState<_DuaDetailSheet> createState() => _DuaDetailSheetState();
}

class _DuaDetailSheetState extends ConsumerState<_DuaDetailSheet> {
  late final TextEditingController _noteController;
  bool _savingNote = false;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(
      text: widget.state?.personalNote ?? '',
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final bottomPadding = MediaQuery.viewInsetsOf(context).bottom;
    final isFavorite = widget.state?.isFavorite ?? false;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RoundBadge(
                  icon: _iconForKey(widget.category?.iconKey ?? 'menu_book'),
                  color: tokens.dua,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.entry.title,
                        style: textTheme.titleLarge?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        widget.category?.name ?? l10n.dua,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l10n.reminder,
                  onPressed: () => _showDuaReminderSheet(
                    context,
                    widget.entry,
                    widget.reminder,
                  ),
                  icon: Icon(
                    widget.reminder?.isEnabled ?? false
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_none_rounded,
                    color: tokens.dua,
                  ),
                ),
                IconButton(
                  tooltip: isFavorite ? l10n.removeFavorite : l10n.favorite,
                  onPressed: () => ref
                      .read(duaRepositoryProvider)
                      .setFavorite(
                        duaId: widget.entry.id,
                        isFavorite: !isFavorite,
                      ),
                  icon: Icon(
                    isFavorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: tokens.dua,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            _DetailPanel(
              child: Text(
                widget.entry.arabicText,
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                style: textTheme.headlineMedium?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w800,
                  height: 1.8,
                ),
              ),
            ),
            if (widget.entry.transliteration != null) ...[
              const SizedBox(height: AppSpacing.md),
              _DetailTextBlock(
                title: l10n.transliteration,
                value: widget.entry.transliteration!,
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            _DetailTextBlock(
              title: l10n.meaning,
              value: widget.entry.englishMeaning,
            ),
            if (widget.entry.banglaMeaning != null) ...[
              const SizedBox(height: AppSpacing.md),
              _DetailTextBlock(
                title: l10n.banglaMeaning,
                value: widget.entry.banglaMeaning!,
              ),
            ],
            if (widget.entry.benefitNote != null) ...[
              const SizedBox(height: AppSpacing.md),
              _DetailTextBlock(
                title: l10n.note,
                value: widget.entry.benefitNote!,
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            _DetailTextBlock(
              title: l10n.source,
              value: widget.entry.sourceReference,
            ),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: _noteController,
              minLines: 2,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: l10n.personalNote,
                hintText: l10n.addPersonalNote,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _savingNote ? null : _saveNote,
                icon: const Icon(Icons.save_outlined),
                label: Text(l10n.saveNote),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveNote() async {
    setState(() => _savingNote = true);

    await ref
        .read(duaRepositoryProvider)
        .setPersonalNote(
          duaId: widget.entry.id,
          personalNote: _noteController.text,
        );

    if (mounted) {
      Navigator.of(context).pop();
    }
  }
}

class _DetailTextBlock extends StatelessWidget {
  const _DetailTextBlock({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return _DetailPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: textTheme.labelLarge?.copyWith(
              color: tokens.dua,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurface,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailPanel extends StatelessWidget {
  const _DetailPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: tokens.outlineSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: child,
      ),
    );
  }
}

class _SourcePill extends StatelessWidget {
  const _SourcePill({required this.source});

  final String source;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.dua.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: tokens.dua.withValues(alpha: 0.36)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.verified_outlined, color: tokens.dua, size: 16),
            const SizedBox(width: AppSpacing.xs),
            Text(
              '${l10n.source}: $source',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: color.withValues(alpha: 0.42)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: AppSpacing.sm),
            Text(
              '$label: $value',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundBadge extends StatelessWidget {
  const _RoundBadge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.14),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: SizedBox(
        width: 44,
        height: 44,
        child: Icon(icon, color: color, size: 24),
      ),
    );
  }
}

class _DuaEmptyState extends StatelessWidget {
  const _DuaEmptyState({required this.onClearSearch});

  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return DecoratedBox(
      decoration: _panelDecoration(context),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _RoundBadge(icon: Icons.search_off_rounded, color: tokens.dua),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.noDuasFound,
              style: textTheme.titleLarge?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton.icon(
              onPressed: onClearSearch,
              icon: const Icon(Icons.close_rounded),
              label: Text(l10n.clearSearch),
            ),
          ],
        ),
      ),
    );
  }
}

class _DuaLoadingCard extends StatelessWidget {
  const _DuaLoadingCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: CircularProgressIndicator(color: context.tokens.dua),
        ),
      ),
    );
  }
}

class _DuaErrorCard extends StatelessWidget {
  const _DuaErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: colorScheme.error),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: colorScheme.onSurface),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

BoxDecoration _panelDecoration(BuildContext context) {
  final colorScheme = Theme.of(context).colorScheme;
  final tokens = context.tokens;

  return BoxDecoration(
    color: colorScheme.surface,
    borderRadius: BorderRadius.circular(AppRadius.md),
    border: Border.all(color: tokens.dua.withValues(alpha: 0.35)),
    boxShadow: [
      BoxShadow(
        color: colorScheme.shadow.withValues(alpha: 0.08),
        blurRadius: 18,
        offset: const Offset(0, 6),
      ),
    ],
  );
}

Future<void> _showDuaDetailSheet(
  BuildContext context,
  DuaEntry entry,
  DuaCategory? category,
  DuaUserState? state,
  ReminderRule? reminder,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _DuaDetailSheet(
      entry: entry,
      category: category,
      state: state,
      reminder: reminder,
    ),
  );
}

Future<void> _showDuaReminderSheet(
  BuildContext context,
  DuaEntry entry,
  ReminderRule? reminder,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => ReminderSheet(
      targetType: ReminderTargetType.duaEntry,
      targetId: entry.id,
      title: entry.title,
      accentColor: context.tokens.dua,
      icon: Icons.notifications_active_outlined,
      reminder: reminder,
    ),
  );
}

List<DuaEntry> _filteredEntries({
  required List<DuaEntry> entries,
  required Map<String, DuaUserState> statesByDuaId,
  required String? selectedFilter,
  required String query,
}) {
  return entries.where((entry) {
    if (selectedFilter == _favoriteFilterId) {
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

IconData _iconForKey(String iconKey) {
  return switch (iconKey) {
    'auto_awesome' => Icons.auto_awesome_rounded,
    'brightness_3' => Icons.brightness_3_rounded,
    'school' => Icons.school_outlined,
    'menu_book' => Icons.menu_book_rounded,
    _ => Icons.volunteer_activism_rounded,
  };
}
