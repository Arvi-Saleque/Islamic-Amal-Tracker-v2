import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'quran_audio_entry.dart';
import '../data/quran_playlist_import.dart';
import 'widgets/quran_add_to_playlist_sheet.dart';
import 'widgets/quran_playlist_parts.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../../shared/widgets/navigation/premium_bottom_nav_bar.dart';
import '../data/quran_reader_store.dart';
import '../data/quran_repository.dart';
import '../data/quran_translation_repository.dart';
import '../domain/quran_collections.dart';
import '../domain/quran_models.dart';
import '../domain/quran_saved_search.dart';
import 'quran_collections_screen.dart';
import 'quran_l10n.dart';
import 'quran_open.dart';
import 'quran_search_screen.dart';
import 'widgets/quran_ayah_marks.dart';
import 'widgets/quran_collection_look.dart';
import 'widgets/quran_collection_sheet.dart';
import 'widgets/quran_look.dart';
import 'widgets/quran_range_picker.dart';
import 'widgets/quran_saved_ayah_card.dart';
import 'widgets/quran_saved_home.dart' show QuranSortButton;
import 'widgets/quran_state_views.dart';
import 'widgets/quran_surah_picker.dart';

/// Opens collection [id] inside the current tab (the bottom bar stays).
Future<void> openQuranCollection(BuildContext context, String id) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => QuranCollectionScreen(id: id)),
    );

/// Screen 08, one collection: its icon, name and count with a ⋯ to manage
/// it, a search inside it, "আয়াত যোগ করুন" (from bookmarks, a surah's
/// ayahs or the Quran search), the sort (with the user's own order by
/// dragging) and the ayahs as cards. "পড়ুন" or the ayah opens the reader.
class QuranCollectionScreen extends ConsumerStatefulWidget {
  const QuranCollectionScreen({required this.id, super.key});

  final String id;

  @override
  ConsumerState<QuranCollectionScreen> createState() =>
      _QuranCollectionScreenState();
}

class _QuranCollectionScreenState extends ConsumerState<QuranCollectionScreen> {
  final _search = TextEditingController();
  QuranSavedSort _sort = QuranSavedSort.newest;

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

  void _snack(String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), action: action));
  }

  Future<void> _onCollectionMenu(String action, QuranCollection c) async {
    final store = ref.read(quranReaderStoreProvider);
    switch (action) {
      case 'pin':
        await store.setCollectionPinned(c.id, pinned: !c.pinned);
      case 'edit':
        await showQuranCollectionEditor(context, editing: c);
      case 'delete':
        if (!await quranConfirmDeleteCollection(context, c) || !mounted) {
          return;
        }
        final l10n = AppLocalizations.of(context);
        final messenger = ScaffoldMessenger.of(context);
        final removed = await store.deleteCollection(c.id);
        if (!mounted) return;
        Navigator.of(context).maybePop();
        if (removed != null) {
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(l10n.quranCollectionDeleted),
                action: SnackBarAction(
                  label: l10n.quranFindUndo,
                  onPressed: () =>
                      store.restoreCollection(removed.$1, removed.$2),
                ),
              ),
            );
        }
    }
  }

  Future<void> _addAyahs(QuranCollection c) async {
    final l10n = AppLocalizations.of(context);
    final how = await showAppBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetContext) {
        final tokens = sheetContext.tokens;
        final theme = Theme.of(sheetContext);
        Widget row(String value, IconData icon, String label) => ListTile(
          minTileHeight: 56,
          contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          leading: Icon(icon, color: tokens.quranInk),
          title: Text(
            label,
            style: theme.textTheme.titleSmall?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          trailing: Icon(
            Icons.chevron_right_rounded,
            color: tokens.textSecondary,
          ),
          onTap: () => Navigator.of(sheetContext).pop(value),
        );
        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                child: Text(
                  l10n.quranAddToNamed(c.name),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              row(
                'bookmarks',
                Icons.bookmarks_outlined,
                l10n.quranAddFromBookmarks,
              ),
              row(
                'surah',
                Icons.format_list_numbered_rounded,
                l10n.quranAddFromSurah,
              ),
              row('search', Icons.search_rounded, l10n.quranAddFromSearch),
            ],
          ),
        );
      },
    );
    if (!mounted) return;
    switch (how) {
      case 'bookmarks':
        await _addFromBookmarks(c);
      case 'surah':
        await _addFromSurah(c);
      case 'search':
        await openQuranSearchToCollect(context, c.id);
    }
  }

  Future<void> _addRefs(QuranCollection c, List<QuranRef> refs) async {
    if (refs.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    final added = await ref
        .read(quranReaderStoreProvider)
        .addToCollection(c.id, refs);
    if (!mounted) return;
    _snack(
      added == 0
          ? l10n.quranAlreadyInCollection
          : l10n.quranAddedToCollection(context.qn(added)),
    );
  }

  Future<void> _addFromSurah(QuranCollection c) async {
    final data = ref.read(quranDataProvider).value;
    if (data == null) return;
    final surah = await showQuranSurahPicker(context);
    if (surah == null || surah == quranAllSurahsPick || !mounted) return;
    final range = await showQuranAyahRangePicker(
      context,
      surah: surah,
      ayahCount: data.surah(surah).ayahCount,
    );
    if (range == null || !mounted) return;
    await _addRefs(c, [
      for (var a = range.from; a <= range.to; a++) QuranRef(surah, a),
    ]);
  }

  Future<void> _addFromBookmarks(QuranCollection c) async {
    final l10n = AppLocalizations.of(context);
    final bookmarks = [
      for (final b in ref.read(quranBookmarksProvider).value ?? const [])
        if (!c.contains(b.ref)) b,
    ];
    if (bookmarks.isEmpty) {
      _snack(l10n.quranAllBookmarksIn);
      return;
    }
    final picked = await showAppBottomSheet<List<QuranRef>>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _PickBookmarks(
        refs: [for (final b in bookmarks) b.ref],
        title: l10n.quranAddToNamed(c.name),
      ),
    );
    if (picked == null || !mounted) return;
    await _addRefs(c, picked);
  }

  Future<String?> _pickOther(QuranCollection current) async {
    final l10n = AppLocalizations.of(context);
    final others = [
      for (final c in sortQuranCollections(
        ref.read(quranCollectionsProvider).value ?? const [],
        QuranCollectionSort.custom,
      ))
        if (c.id != current.id) c,
    ];
    return showAppBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetContext) {
        final tokens = sheetContext.tokens;
        final theme = Theme.of(sheetContext);
        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                child: Text(
                  l10n.quranPickCollection,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (others.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text(
                    l10n.quranNoOtherCollection,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ),
              for (final o in others)
                ListTile(
                  minTileHeight: 60,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  leading: QuranCollectionTile(
                    icon: o.icon,
                    color: o.color,
                    size: 40,
                  ),
                  title: Text(o.name),
                  subtitle: Text(
                    l10n.quranCollectionAyahCount(sheetContext.qn(o.count)),
                  ),
                  onTap: () => Navigator.of(sheetContext).pop(o.id),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  0,
                ),
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final made = await showQuranCollectionEditor(sheetContext);
                    if (made != null && sheetContext.mounted) {
                      Navigator.of(sheetContext).pop(made.id);
                    }
                  },
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l10n.quranNewCollection),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _onAyahMenu(
    String action,
    QuranCollection c,
    QuranRef at,
  ) async {
    final l10n = AppLocalizations.of(context);
    final store = ref.read(quranReaderStoreProvider);
    switch (action) {
      case 'copy':
        final to = await _pickOther(c);
        if (to == null || !mounted) return;
        await store.addToCollection(to, [at]);
        if (!mounted) return;
        _snack(l10n.quranAddedTo(_nameOf(to)));
      case 'move':
        final to = await _pickOther(c);
        if (to == null || !mounted) return;
        await store.moveToCollection(at, from: c.id, to: to);
        if (!mounted) return;
        _snack(l10n.quranMovedTo(_nameOf(to)));
      case 'share':
        await quranShareSavedAyah(context, ref, at);
      case 'remove':
        final removed = await store.removeFromCollection(c.id, at);
        if (!mounted || removed == null) return;
        _snack(
          l10n.quranRemovedFromCollection,
          action: SnackBarAction(
            label: l10n.quranFindUndo,
            onPressed: () => store.restoreToCollection(c.id, removed),
          ),
        );
    }
  }

  String _nameOf(String id) =>
      (ref.read(quranCollectionsProvider).value ?? const [])
          .where((c) => c.id == id)
          .firstOrNull
          ?.name ??
      '';

  /// The whole collection, in the order shown, into a playlist (only its
  /// ayahs; never its name).
  Future<void> _addCollection(QuranCollection c) async {
    final pick = await ref
        .read(quranPlaylistImporterProvider)
        .fromCollection(c.id, sort: _sort);
    if (!mounted || pick.isEmpty) return;
    await showQuranAddToPlaylistSheet(
      context,
      what: c.name,
      targets: pick.targets,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final async = ref.watch(quranCollectionsProvider);
    final c = async.value?.where((x) => x.id == widget.id).firstOrNull;
    final bottom = kIamBottomNavHeight + kIamFabNavGap + AppSpacing.lg;

    if (c == null) {
      return Scaffold(
        backgroundColor: tokens.pageBackground,
        appBar: AppBar(backgroundColor: tokens.pageBackground),
        body: async.isLoading
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: EdgeInsets.all(tokens.pagePadding),
                child: QuranStateCard(
                  icon: Icons.folder_off_outlined,
                  title: l10n.quranCollectionGone,
                ),
              ),
      );
    }

    final data = ref.watch(quranDataProvider).value;
    final translations = ref.watch(quranShownTranslationsProvider);
    final query = QuranSavedQuery(_search.text);
    final items = [
      for (final i in sortQuranSaved(
        c.items,
        _sort,
        refOf: (i) => i.ref,
        savedAt: (i) => i.addedAt,
      ))
        if (query.matches(
          i.ref,
          arabic: data != null && data.isValid(i.ref) ? data.text(i.ref) : null,
          meaning:
              data != null && data.isValid(i.ref) && translations.isNotEmpty
              ? translations.first.textAt(data.indexOf(i.ref))
              : null,
        ))
          i,
    ];
    final dragging = _sort == QuranSavedSort.custom && query.isEmpty;

    final header = Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs,
        0,
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: l10n.quranBack,
            onPressed: () => Navigator.of(context).maybePop(),
            icon: Icon(Icons.arrow_back_rounded, color: tokens.quranInk),
          ),
          QuranCollectionTile(icon: c.icon, color: c.color, size: 56),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  l10n.quranCollectionAyahCount(context.qn(c.count)),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          QuranCollectionMenu(
            collection: c,
            reorder: false,
            onSelected: (a) => _onCollectionMenu(a, c),
          ),
        ],
      ),
    );

    final controls = Padding(
      padding: EdgeInsets.fromLTRB(
        tokens.pagePadding,
        AppSpacing.md,
        tokens.pagePadding,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (c.items.isNotEmpty)
            TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.quranSearchInCollection,
                prefixIcon: Icon(Icons.search_rounded, color: tokens.quranInk),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: l10n.quranClearText,
                        onPressed: _search.clear,
                        icon: const Icon(Icons.close_rounded),
                      ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  borderSide: BorderSide(
                    color: tokens.quranAccent.withValues(alpha: 0.4),
                  ),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Flexible(
                child: TextButton.icon(
                  onPressed: () => _addAyahs(c),
                  style: TextButton.styleFrom(
                    foregroundColor: tokens.textPrimary,
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsetsDirectional.only(
                      end: AppSpacing.sm,
                    ),
                    textStyle: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  icon: Icon(
                    Icons.add_rounded,
                    color: tokens.quranInk,
                    size: 28,
                  ),
                  label: Text(
                    l10n.quranAddAyahs,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const Spacer(),
              if (c.items.length > 1)
                Flexible(
                  child: QuranSortButton<QuranSavedSort>(
                    value: _sort,
                    labels: {
                      QuranSavedSort.newest: l10n.quranSortRecentlyAdded,
                      QuranSavedSort.oldest: l10n.quranSortOldest,
                      QuranSavedSort.mushaf: l10n.quranSortMushaf,
                      QuranSavedSort.custom: l10n.quranSortCustom,
                    },
                    onChanged: (s) => setState(() => _sort = s),
                  ),
                ),
            ],
          ),
          if (c.items.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            QuranListenAllRow(
              onListen: () => unawaited(
                quranPlayPicked(
                  context,
                  ref,
                  (labels) => ref
                      .read(quranPlaylistImporterProvider)
                      .playCollection(c.id, labels, sort: _sort),
                ),
              ),
              onAdd: () => unawaited(_addCollection(c)),
            ),
          ],
          if (dragging && c.items.length > 1)
            Text(
              l10n.quranReorderHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
        ],
      ),
    );

    Widget card(QuranCollectionItem i, int index) => Padding(
      key: ValueKey(i.ref),
      padding: EdgeInsets.fromLTRB(
        dragging ? AppSpacing.xs : tokens.pagePadding,
        0,
        tokens.pagePadding,
        AppSpacing.md,
      ),
      child: QuranSavedAyahCard(
        ayah: i.ref,
        tinted: false,
        onOpen: () => openQuranAt(context, ref, i.ref, highlight: true),
        leading: dragging
            ? ReorderableDragStartListener(
                index: index,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Icon(
                    Icons.drag_indicator_rounded,
                    color: tokens.textSecondary,
                  ),
                ),
              )
            : null,
        actions: [
          QuranCardAction(
            Icons.headphones_rounded,
            l10n.quranListenAyahOnly,
            () => unawaited(listenQuranAyah(context, i.ref)),
          ),
          QuranCardAction(
            Icons.playlist_add_rounded,
            l10n.quranPlaylistAddShort,
            () => unawaited(showQuranAddAyahsToPlaylist(context, [i.ref])),
          ),
          ...quranMarkActions(context, ref, i.ref),
          QuranCardAction(
            Icons.library_add_outlined,
            l10n.quranCopyToCollection,
            () => _onAyahMenu('copy', c, i.ref),
          ),
          QuranCardAction(
            Icons.drive_file_move_outline,
            l10n.quranMoveToCollection,
            () => _onAyahMenu('move', c, i.ref),
          ),
          QuranCardAction(
            Icons.share_outlined,
            l10n.quranShare,
            () => _onAyahMenu('share', c, i.ref),
          ),
          QuranCardAction(
            Icons.remove_circle_outline_rounded,
            l10n.quranRemoveFromCollection,
            () => _onAyahMenu('remove', c, i.ref),
            danger: true,
          ),
        ],
        footer: Row(
          children: [
            QuranAyahMarks(ayah: i.ref, leadingLine: false),
            const Spacer(),
            TextButton(
              onPressed: () =>
                  openQuranAt(context, ref, i.ref, highlight: true),
              style: TextButton.styleFrom(
                foregroundColor: tokens.textPrimary,
                minimumSize: const Size(48, 44),
                textStyle: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l10n.quranReadAyah),
                  Icon(Icons.chevron_right_rounded, color: tokens.quranInk),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    final Widget body;
    if (c.items.isEmpty) {
      body = ListView(
        padding: EdgeInsets.only(bottom: bottom),
        children: [
          controls,
          Padding(
            padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
            child: QuranStateCard(
              icon: Icons.bookmark_add_outlined,
              title: l10n.quranCollectionEmpty,
              actionLabel: l10n.quranAddAyahs,
              onAction: () => _addAyahs(c),
            ),
          ),
        ],
      );
    } else if (dragging) {
      body = ReorderableListView.builder(
        padding: EdgeInsets.only(bottom: bottom),
        header: controls,
        buildDefaultDragHandles: false,
        itemCount: items.length,
        onReorder: (from, to) {
          if (to > from) to -= 1;
          final next = [...items]..removeAt(from);
          next.insert(to, items[from]);
          ref.read(quranReaderStoreProvider).reorderCollectionItems(c.id, [
            for (final i in next) i.ref,
          ]);
        },
        itemBuilder: (context, i) => card(items[i], i),
      );
    } else {
      body = ListView.builder(
        padding: EdgeInsets.only(bottom: bottom),
        itemCount: items.length + 1,
        itemBuilder: (context, i) {
          if (i == 0) return controls;
          return card(items[i - 1], i - 1);
        },
      );
    }

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            header,
            Expanded(
              child: items.isEmpty && c.items.isNotEmpty
                  ? ListView(
                      padding: EdgeInsets.only(bottom: bottom),
                      children: [
                        controls,
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: tokens.pagePadding,
                          ),
                          child: QuranStateCard(
                            icon: Icons.search_off_rounded,
                            title: l10n.quranSavedNoMatch,
                          ),
                        ),
                      ],
                    )
                  : body,
            ),
          ],
        ),
      ),
    );
  }
}

/// A list of bookmarked ayahs to tick; returns the ticked ones.
class _PickBookmarks extends StatefulWidget {
  const _PickBookmarks({required this.refs, required this.title});

  final List<QuranRef> refs;
  final String title;

  @override
  State<_PickBookmarks> createState() => _PickBookmarksState();
}

class _PickBookmarksState extends State<_PickBookmarks> {
  final _picked = <QuranRef>{};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.title,
            style: theme.textTheme.titleLarge?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final r in widget.refs)
                  CheckboxListTile(
                    value: _picked.contains(r),
                    activeColor: tokens.quranAccent,
                    checkColor: tokens.quranOnAccent,
                    contentPadding: EdgeInsets.zero,
                    title: Text(quranShortAyahLabel(context, r)),
                    onChanged: (_) => setState(() {
                      if (!_picked.remove(r)) _picked.add(r);
                    }),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          QuranPrimaryButton(
            icon: Icons.add_rounded,
            label: l10n.quranAddSelected(context.qn(_picked.length)),
            onPressed: _picked.isEmpty
                ? null
                : () => Navigator.of(context).pop([
                    for (final r in widget.refs)
                      if (_picked.contains(r)) r,
                  ]),
          ),
        ],
      ),
    );
  }
}
