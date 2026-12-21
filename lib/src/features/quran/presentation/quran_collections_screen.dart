import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/navigation/premium_bottom_nav_bar.dart';
import '../data/quran_reader_store.dart';
import '../domain/quran_collections.dart';
import 'quran_collection_screen.dart';
import 'quran_l10n.dart';
import 'widgets/quran_collection_look.dart';
import 'widgets/quran_collection_sheet.dart';
import 'widgets/quran_look.dart';
import 'widgets/quran_saved_home.dart' show QuranSortButton;
import 'widgets/quran_state_views.dart';

/// Opens "আমার কালেকশন" inside the current tab (the bottom bar stays).
Future<void> openQuranCollections(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const QuranCollectionsScreen()));

/// Screen 07, "আমার কালেকশন": every collection as a card (its icon and
/// colour, name, count, the ayah added last), a name search, the sort
/// (pinned always on top), and each card's ⋯: pin, edit (screen 03),
/// change the order (drag) and delete (asks first; the ayahs stay
/// bookmarked).
class QuranCollectionsScreen extends ConsumerStatefulWidget {
  const QuranCollectionsScreen({super.key});

  @override
  ConsumerState<QuranCollectionsScreen> createState() =>
      _QuranCollectionsScreenState();
}

class _QuranCollectionsScreenState
    extends ConsumerState<QuranCollectionsScreen> {
  QuranCollectionSort _sort = QuranCollectionSort.updated;
  bool _searching = false;
  bool _reordering = false;
  final _search = TextEditingController();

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

  Future<void> _create() async {
    final made = await showQuranCollectionEditor(context);
    if (made == null || !mounted) return;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(l10n.quranCollectionCreated(made.name))),
      );
  }

  Future<void> _delete(QuranCollection c) async {
    final l10n = AppLocalizations.of(context);
    if (!await quranConfirmDeleteCollection(context, c) || !mounted) return;
    final store = ref.read(quranReaderStoreProvider);
    final removed = await store.deleteCollection(c.id);
    if (!mounted || removed == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.quranCollectionDeleted),
          action: SnackBarAction(
            label: l10n.quranFindUndo,
            onPressed: () => store.restoreCollection(removed.$1, removed.$2),
          ),
        ),
      );
  }

  void _onMenu(String action, QuranCollection c) {
    final store = ref.read(quranReaderStoreProvider);
    switch (action) {
      case 'pin':
        store.setCollectionPinned(c.id, pinned: !c.pinned);
      case 'edit':
        showQuranCollectionEditor(context, editing: c);
      case 'reorder':
        _search.clear();
        setState(() {
          _sort = QuranCollectionSort.custom;
          _searching = false;
          _reordering = true;
        });
      case 'delete':
        _delete(c);
    }
  }

  void _reorder(List<QuranCollection> shown, int from, int to) {
    if (to > from) to -= 1;
    // Pinned ones stay above the others.
    final pinnedCount = shown.where((c) => c.pinned).length;
    final moving = shown[from];
    to = moving.pinned
        ? to.clamp(0, pinnedCount - 1)
        : to.clamp(pinnedCount, shown.length - 1);
    final next = [...shown]..removeAt(from);
    next.insert(to, moving);
    ref.read(quranReaderStoreProvider).reorderCollections([
      for (final c in next) c.id,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final async = ref.watch(quranCollectionsProvider);
    final list = async.value ?? const <QuranCollection>[];
    final key = quranCollectionNameKey(_search.text);
    final shown = [
      for (final c in sortQuranCollections(list, _sort))
        if (key.isEmpty || quranCollectionNameKey(c.name).contains(key)) c,
    ];
    final bottom = kIamBottomNavHeight + kIamFabNavGap + AppSpacing.lg;

    final header = Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.sm,
        0,
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: l10n.quranBack,
            onPressed: () => Navigator.of(context).maybePop(),
            icon: Icon(Icons.arrow_back_rounded, color: tokens.quranInk),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.quranMyCollections,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  l10n.quranCollectionsCount(context.qn(list.length)),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (_reordering)
            TextButton(
              onPressed: () => setState(() => _reordering = false),
              child: Text(l10n.done),
            )
          else
            IconButton(
              tooltip: l10n.quranSearchCollections,
              onPressed: () => setState(() {
                _searching = !_searching;
                if (!_searching) _search.clear();
              }),
              icon: Icon(
                _searching ? Icons.close_rounded : Icons.search_rounded,
                color: tokens.quranInk,
              ),
            ),
        ],
      ),
    );

    final controls = Padding(
      padding: EdgeInsets.fromLTRB(
        tokens.pagePadding,
        AppSpacing.md,
        tokens.pagePadding,
        AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_searching) ...[
            TextField(
              controller: _search,
              autofocus: true,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.quranSearchCollections,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (_reordering)
            Text(
              l10n.quranReorderHint,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tokens.textSecondary,
              ),
            )
          else ...[
            OutlinedButton.icon(
              onPressed: _create,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                backgroundColor: tokens.quranSoft,
                foregroundColor: tokens.textPrimary,
                side: BorderSide(color: tokens.quranAccent),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                textStyle: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              icon: Icon(Icons.add_rounded, color: tokens.quranInk, size: 28),
              label: Text(l10n.quranNewCollection),
            ),
            if (list.isNotEmpty)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: QuranSortButton<QuranCollectionSort>(
                  value: _sort,
                  labels: {
                    QuranCollectionSort.updated: l10n.quranSortUpdated,
                    QuranCollectionSort.name: l10n.quranSortName,
                    QuranCollectionSort.mostAyahs: l10n.quranSortMostAyahs,
                    QuranCollectionSort.custom: l10n.quranSortCustom,
                  },
                  onChanged: (s) => setState(() => _sort = s),
                ),
              ),
          ],
        ],
      ),
    );

    Widget card(QuranCollection c, {Widget? handle}) => Padding(
      key: ValueKey(c.id),
      padding: EdgeInsets.fromLTRB(
        tokens.pagePadding,
        0,
        tokens.pagePadding,
        AppSpacing.md,
      ),
      child: QuranCollectionCard(
        collection: c,
        handle: handle,
        onTap: _reordering ? null : () => openQuranCollection(context, c.id),
        onMenu: (a) => _onMenu(a, c),
      ),
    );

    Widget body;
    if (async.isLoading && async.value == null) {
      body = const Center(child: CircularProgressIndicator());
    } else if (list.isEmpty) {
      body = ListView(
        padding: EdgeInsets.only(bottom: bottom),
        children: [
          controls,
          Padding(
            padding: EdgeInsets.all(tokens.pagePadding),
            child: QuranStateCard(
              icon: Icons.folder_open_rounded,
              title: l10n.quranNoCollectionsTitle,
              body: l10n.quranNoCollectionsBody,
            ),
          ),
        ],
      );
    } else if (_reordering) {
      body = ReorderableListView.builder(
        padding: EdgeInsets.only(bottom: bottom),
        header: controls,
        buildDefaultDragHandles: false,
        itemCount: shown.length,
        onReorder: (from, to) => _reorder(shown, from, to),
        itemBuilder: (context, i) => card(
          shown[i],
          handle: ReorderableDragStartListener(
            index: i,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Icon(
                Icons.drag_indicator_rounded,
                color: tokens.textSecondary,
              ),
            ),
          ),
        ),
      );
    } else {
      body = ListView(
        padding: EdgeInsets.only(bottom: bottom),
        children: [
          controls,
          if (shown.isEmpty)
            Padding(
              padding: EdgeInsets.all(tokens.pagePadding),
              child: QuranStateCard(
                icon: Icons.search_off_rounded,
                title: l10n.quranNoCollectionMatch,
              ),
            )
          else
            for (final c in shown) card(c),
        ],
      );
    }

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            header,
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

/// A collection on screen 07: icon tile, name, count, ⋯, and the ayah
/// added last.
class QuranCollectionCard extends StatelessWidget {
  const QuranCollectionCard({
    required this.collection,
    required this.onTap,
    required this.onMenu,
    this.handle,
    super.key,
  });

  final QuranCollection collection;
  final VoidCallback? onTap;
  final ValueChanged<String> onMenu;
  final Widget? handle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final c = collection;
    final last = c.lastAdded;
    return Material(
      color: tokens.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        side: BorderSide(color: tokens.quranAccent.withValues(alpha: 0.3)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ?handle,
                  QuranCollectionTile(icon: c.icon, color: c.color, size: 60),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                c.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: tokens.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (c.pinned) ...[
                              const SizedBox(width: AppSpacing.xs),
                              Icon(
                                Icons.push_pin_rounded,
                                size: 18,
                                color: tokens.quranInk,
                                semanticLabel: l10n.quranPinned,
                              ),
                            ],
                          ],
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
                  if (handle == null)
                    QuranCollectionMenu(collection: c, onSelected: onMenu),
                ],
              ),
              Divider(color: tokens.borderColor, height: AppSpacing.lg),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 36),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        last == null
                            ? l10n.quranCollectionEmpty
                            : l10n.quranLastAdded(
                                quranShortAyahLabel(context, last.ref),
                              ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                    if (handle == null)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          end: AppSpacing.sm,
                        ),
                        child: Icon(
                          Icons.chevron_right_rounded,
                          color: tokens.quranInk,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A collection's ⋯: pin, edit, change the order (screen 07 only, when
/// [reorder]), delete.
class QuranCollectionMenu extends StatelessWidget {
  const QuranCollectionMenu({
    required this.collection,
    required this.onSelected,
    this.reorder = true,
    super.key,
  });

  final QuranCollection collection;
  final ValueChanged<String> onSelected;
  final bool reorder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    PopupMenuItem<String> item(
      String value,
      IconData icon,
      String label, {
      bool danger = false,
    }) => PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: danger ? tokens.dangerColor : tokens.quranInk,
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                color: danger ? tokens.dangerColor : tokens.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );

    return PopupMenuButton<String>(
      tooltip: l10n.quranCollectionManage,
      icon: Icon(Icons.more_horiz_rounded, color: tokens.textPrimary),
      onSelected: onSelected,
      itemBuilder: (_) => [
        item(
          'pin',
          collection.pinned ? Icons.push_pin_outlined : Icons.push_pin_rounded,
          collection.pinned ? l10n.quranUnpin : l10n.quranPinTop,
        ),
        item('edit', Icons.edit_outlined, l10n.quranEditAction),
        if (reorder)
          item('reorder', Icons.swap_vert_rounded, l10n.quranReorderAction),
        item(
          'delete',
          Icons.delete_outline_rounded,
          l10n.quranDeleteAction,
          danger: true,
        ),
      ],
    );
  }
}

/// Asks before a collection is deleted; says its ayahs stay bookmarked.
Future<bool> quranConfirmDeleteCollection(
  BuildContext context,
  QuranCollection c,
) async {
  final l10n = AppLocalizations.of(context);
  final tokens = context.tokens;
  final ok = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.quranDeleteCollectionTitle(c.name)),
      content: Text(l10n.quranDeleteCollectionBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: TextButton.styleFrom(foregroundColor: tokens.dangerColor),
          child: Text(l10n.quranDeleteAction),
        ),
      ],
    ),
  );
  return ok == true;
}
