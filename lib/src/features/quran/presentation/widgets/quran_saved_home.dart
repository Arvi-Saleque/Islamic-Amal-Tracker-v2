import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../quran_audio_entry.dart';
import '../../data/quran_playlist_import.dart';
import 'quran_add_to_playlist_sheet.dart';
import 'quran_playlist_parts.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_mark_palette.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../data/quran_reader_store.dart';
import '../../data/quran_repository.dart';
import '../../data/quran_translation_repository.dart';
import '../../domain/quran_collections.dart';
import '../../domain/quran_models.dart';
import '../../domain/quran_saved_search.dart';
import '../quran_collections_screen.dart';
import '../quran_highlights_screen.dart';
import '../quran_l10n.dart';
import '../quran_notes_screen.dart';
import 'quran_ayah_marks.dart';
import 'quran_bookmark_actions.dart';
import 'quran_collection_look.dart';
import 'quran_collection_sheet.dart';
import 'quran_highlight_sheet.dart';
import 'quran_look.dart';
import 'quran_saved_ayah_card.dart';
import 'quran_state_views.dart';

/// Screen 06, the Quran home's "বুকমার্ক" tab: a search among the saved
/// ayahs with a filter, the quick cards (collections with their count),
/// and the bookmarked ayahs as cards, sorted as the user picks. A card
/// opens its ayah in the reader.
class QuranSavedHome extends ConsumerStatefulWidget {
  const QuranSavedHome({required this.onOpen, super.key});

  final ValueChanged<QuranRef> onOpen;

  @override
  ConsumerState<QuranSavedHome> createState() => _QuranSavedHomeState();
}

class _QuranSavedHomeState extends ConsumerState<QuranSavedHome> {
  final _search = TextEditingController();
  QuranSavedSort _sort = QuranSavedSort.newest;
  String? _collectionFilter;
  AppHighlightColor? _highlightFilter;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openFilter(List<QuranCollection> collections) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final l10n = AppLocalizations.of(context);
    final picked = await showAppBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetContext) {
        final tokens = sheetContext.tokens;
        final theme = Theme.of(sheetContext);
        Widget colorChip(AppHighlightColor? c) {
          final selected = _highlightFilter == c;
          return ChoiceChip(
            selected: selected,
            showCheckmark: false,
            avatar: c == null
                ? null
                : Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: tokens.highlightSwatch(c),
                      shape: BoxShape.circle,
                      border: Border.all(color: tokens.highlightAccent(c)),
                    ),
                  ),
            label: Text(
              c == null
                  ? l10n.quranSavedFilterAll
                  : quranHighlightColorLabel(l10n, c),
            ),
            selectedColor: tokens.quranSoft,
            side: BorderSide(
              color: selected ? tokens.quranAccent : tokens.borderColor,
            ),
            onSelected: (_) =>
                Navigator.of(sheetContext).pop('h:${c?.id ?? ''}'),
          );
        }

        Widget chip(String label, String value, {QuranCollection? c}) {
          final selected = (_collectionFilter ?? '') == value;
          return ChoiceChip(
            selected: selected,
            showCheckmark: false,
            avatar: c == null
                ? null
                : Icon(
                    quranCollectionIconData(c.icon),
                    size: 18,
                    color: selected ? tokens.quranInk : tokens.textSecondary,
                  ),
            label: Text(label),
            selectedColor: tokens.quranSoft,
            side: BorderSide(
              color: selected ? tokens.quranAccent : tokens.borderColor,
            ),
            onSelected: (_) => Navigator.of(sheetContext).pop(value),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.quranSavedFilterTitle,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.quranSavedFilterCollection,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  chip(l10n.quranSavedFilterAll, ''),
                  for (final c in sortQuranCollections(
                    collections,
                    QuranCollectionSort.custom,
                  ))
                    chip(c.name, c.id, c: c),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.quranSavedFilterHighlight,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  colorChip(null),
                  for (final c in AppHighlightColor.values) colorChip(c),
                ],
              ),
            ],
          ),
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (picked.startsWith('h:')) {
        _highlightFilter = AppHighlightColor.byId(picked.substring(2));
      } else {
        _collectionFilter = picked.isEmpty ? null : picked;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final bookmarks = ref.watch(quranBookmarksProvider).value ?? const [];
    final collections = ref.watch(quranCollectionsProvider).value ?? const [];
    final highlightColors = ref.watch(quranHighlightColorsProvider);
    final notes = ref.watch(quranNotesProvider).value ?? const [];
    final highlights = ref.watch(quranHighlightsProvider).value ?? const [];
    final data = ref.watch(quranDataProvider).value;
    final translations = ref.watch(quranShownTranslationsProvider);
    final query = QuranSavedQuery(_search.text);
    final filter = collections
        .where((c) => c.id == _collectionFilter)
        .firstOrNull;
    final ordered = {
      for (final c in sortQuranCollections(
        collections,
        QuranCollectionSort.custom,
      ))
        c.id: c,
    };

    final shown = [
      for (final b in sortQuranSaved(
        bookmarks,
        _sort,
        refOf: (b) => b.ref,
        savedAt: (b) => b.createdAt,
      ))
        if ((filter == null || filter.contains(b.ref)) &&
            (_highlightFilter == null ||
                highlightColors[b.ref] == _highlightFilter) &&
            query.matches(
              b.ref,
              arabic: data != null && data.isValid(b.ref)
                  ? data.text(b.ref)
                  : null,
              meaning:
                  data != null && data.isValid(b.ref) && translations.isNotEmpty
                  ? translations.first.textAt(data.indexOf(b.ref))
                  : null,
            ))
          b,
    ];

    final sortLabels = {
      QuranSavedSort.newest: l10n.quranSortNewest,
      QuranSavedSort.oldest: l10n.quranSortOldest,
      QuranSavedSort.mushaf: l10n.quranSortMushaf,
    };

    return Padding(
      padding: EdgeInsets.fromLTRB(
        tokens.pagePadding,
        AppSpacing.sm,
        tokens.pagePadding,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Search and filter.
          TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l10n.quranSavedSearchHint,
              prefixIcon: Icon(Icons.search_rounded, color: tokens.quranInk),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_search.text.isNotEmpty)
                    IconButton(
                      tooltip: l10n.quranClearText,
                      onPressed: _search.clear,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  IconButton(
                    tooltip: l10n.quranSavedFilter,
                    onPressed: () => _openFilter(collections),
                    icon: Badge(
                      isLabelVisible: filter != null,
                      backgroundColor: tokens.quranAccent,
                      smallSize: 8,
                      child: Icon(Icons.tune_rounded, color: tokens.quranInk),
                    ),
                  ),
                ],
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.xl),
                borderSide: BorderSide(color: tokens.borderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.xl),
                borderSide: BorderSide(
                  color: tokens.quranAccent.withValues(alpha: 0.4),
                ),
              ),
            ),
          ),
          if (filter != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: InputChip(
                avatar: Icon(
                  quranCollectionIconData(filter.icon),
                  size: 18,
                  color: tokens.markInk(filter.color),
                ),
                label: Text(filter.name),
                onDeleted: () => setState(() => _collectionFilter = null),
                deleteButtonTooltipMessage: l10n.quranSavedFilterClear,
              ),
            ),
          ],
          if (_highlightFilter case final c?) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: InputChip(
                avatar: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: tokens.highlightSwatch(c),
                    shape: BoxShape.circle,
                    border: Border.all(color: tokens.highlightAccent(c)),
                  ),
                ),
                label: Text(quranHighlightColorLabel(l10n, c)),
                onDeleted: () => setState(() => _highlightFilter = null),
                deleteButtonTooltipMessage: l10n.quranSavedFilterClear,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          // Quick access.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _QuickCard(
                  icon: Icons.folder_outlined,
                  title: l10n.quranCollectionsCard,
                  count: l10n.quranCountShort(context.qn(collections.length)),
                  onTap: () => openQuranCollections(context),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _QuickCard(
                  icon: Icons.edit_outlined,
                  title: l10n.quranNotesCard,
                  count: l10n.quranCountShort(context.qn(notes.length)),
                  onTap: () => openQuranNotes(context),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _QuickCard(
                  icon: Icons.border_color_outlined,
                  title: l10n.quranHighlightsCard,
                  count: l10n.quranCountShort(context.qn(highlights.length)),
                  onTap: () =>
                      openQuranHighlights(context, colors: {?_highlightFilter}),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.quranBookmarkedAyahs,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              QuranSortButton<QuranSavedSort>(
                value: _sort,
                labels: sortLabels,
                onChanged: (s) => setState(() => _sort = s),
              ),
            ],
          ),
          if (shown.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            QuranListenAllRow(
              onListen: () => unawaited(
                quranPlayPicked(
                  context,
                  ref,
                  (labels) => ref
                      .read(quranPlaylistImporterProvider)
                      .playBookmarks(
                        labels,
                        selected: [for (final b in shown) b.ref],
                      ),
                ),
              ),
              onAdd: () => unawaited(
                showQuranAddAyahsToPlaylist(context, [
                  for (final b in shown) b.ref,
                ]),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          if (bookmarks.isEmpty)
            QuranStateCard(
              icon: Icons.bookmark_border_rounded,
              title: l10n.quranBookmarksEmptyTitle,
              body: l10n.quranBookmarksEmptyBody,
            )
          else if (shown.isEmpty)
            QuranStateCard(
              icon: Icons.search_off_rounded,
              title: l10n.quranSavedNoMatch,
            )
          else
            for (final b in shown)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: QuranSavedAyahCard(
                  key: ValueKey(b.ref),
                  ayah: b.ref,
                  label: b.label,
                  onOpen: () => widget.onOpen(b.ref),
                  actions: [
                    QuranCardAction(
                      Icons.headphones_rounded,
                      l10n.quranListenAyahOnly,
                      () => unawaited(listenQuranAyah(context, b.ref)),
                    ),
                    QuranCardAction(
                      Icons.playlist_add_rounded,
                      l10n.quranPlaylistAddShort,
                      () => unawaited(
                        showQuranAddAyahsToPlaylist(context, [b.ref]),
                      ),
                    ),
                    QuranCardAction(
                      Icons.folder_outlined,
                      l10n.quranChangeCollections,
                      () => showQuranCollectionPicker(context, b.ref),
                    ),
                    ...quranMarkActions(context, ref, b.ref),
                    QuranCardAction(
                      Icons.share_outlined,
                      l10n.quranShare,
                      () => quranShareSavedAyah(context, ref, b.ref),
                    ),
                    QuranCardAction(
                      Icons.bookmark_remove_outlined,
                      l10n.quranBookmarkRemove,
                      () => quranConfirmRemoveBookmark(context, ref, b.ref),
                      danger: true,
                    ),
                  ],
                  footer: Row(
                    children: [
                      Expanded(
                        child: _CollectionTags(
                          collections: [
                            for (final c in ordered.values)
                              if (c.contains(b.ref)) c,
                          ],
                          onAdd: () =>
                              showQuranCollectionPicker(context, b.ref),
                        ),
                      ),
                      QuranAyahMarks(ayah: b.ref),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

/// A quick card: icon, title and count (screen 06).
class _QuickCard extends StatelessWidget {
  const _QuickCard({
    required this.icon,
    required this.title,
    required this.count,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Material(
      color: tokens.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        side: BorderSide(color: tokens.quranAccent.withValues(alpha: 0.35)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.md,
          ),
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: tokens.quranSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: tokens.quranInk, size: 26),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                count,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A saved ayah's collections as tags: the first one and "+N"; none
/// shows "কালেকশনে রাখুন".
class _CollectionTags extends StatelessWidget {
  const _CollectionTags({required this.collections, required this.onAdd});

  final List<QuranCollection> collections;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    if (collections.isEmpty) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          onPressed: onAdd,
          style: TextButton.styleFrom(
            foregroundColor: tokens.quranInk,
            minimumSize: const Size(48, 44),
          ),
          icon: const Icon(Icons.create_new_folder_outlined, size: 20),
          label: Text(
            l10n.quranAddToCollection,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }
    final first = collections.first;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        onTap: onAdd,
        child: Row(
          children: [
            Flexible(
              child: QuranCollectionTag(
                label: first.name,
                icon: first.icon,
                color: first.color,
              ),
            ),
            if (collections.length > 1) ...[
              const SizedBox(width: AppSpacing.xs),
              Text(
                l10n.quranMoreCount(context.qn(collections.length - 1)),
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "সাম্প্রতিক ⌄": the current order's name; a tap lists the others.
class QuranSortButton<T> extends StatelessWidget {
  const QuranSortButton({
    required this.value,
    required this.labels,
    required this.onChanged,
    super.key,
  });

  final T value;
  final Map<T, String> labels;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    return PopupMenuButton<T>(
      tooltip: l10n.quranSortLabel,
      initialValue: value,
      onSelected: onChanged,
      itemBuilder: (_) => [
        for (final e in labels.entries)
          CheckedPopupMenuItem<T>(
            value: e.key,
            checked: e.key == value,
            child: Text(e.value),
          ),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: Text(
                  labels[value] ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
                ),
              ),
            ),
            Icon(Icons.expand_more_rounded, color: tokens.textSecondary),
          ],
        ),
      ),
    );
  }
}
