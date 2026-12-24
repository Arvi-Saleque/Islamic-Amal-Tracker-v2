import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/navigation/premium_bottom_nav_bar.dart';
import '../data/quran_audio_player.dart';
import '../data/quran_audio_service.dart';
import '../data/quran_playlist_import.dart';
import '../data/quran_playlist_player.dart';
import '../data/quran_playlist_resume.dart';
import '../data/quran_playlist_store.dart';
import '../data/quran_repository.dart';
import '../domain/quran_models.dart';
import '../domain/quran_playlist.dart';
import 'quran_audio_ui_common.dart';
import 'quran_l10n.dart';
import 'widgets/quran_look.dart';
import 'widgets/quran_playlist_entry_sheet.dart';
import 'widgets/quran_playlist_offline_card.dart';
import 'widgets/quran_playlist_parts.dart';
import 'widgets/quran_playlist_settings_sheet.dart';
import 'widgets/quran_star_badge.dart';
import 'widgets/quran_state_views.dart';

/// Opens one playlist inside the current tab (the bottom bar stays).
Future<void> openQuranPlaylist(BuildContext context, String id) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => QuranPlaylistScreen(id: id)));

/// One playlist (Playlist Phase 06, docs/notes/quran-playlist.md): its
/// name and counts, its own listening settings, "প্লেলিস্ট শুনুন" (or
/// "চালিয়ে যান" where it stopped), listening offline, and its items in
/// order: tap to listen from one, drag to reorder, ⋯ to change or remove
/// one (with undo), "অংশ যোগ করুন" with the surah picker and separate ayah
/// boxes.
class QuranPlaylistScreen extends ConsumerStatefulWidget {
  const QuranPlaylistScreen({required this.id, super.key});

  final String id;

  @override
  ConsumerState<QuranPlaylistScreen> createState() =>
      _QuranPlaylistScreenState();
}

class _QuranPlaylistScreenState extends ConsumerState<QuranPlaylistScreen> {
  QuranPlaylistResumePoint? _point;
  QuranAudioStatus? _lastStatus;
  QuranAudioController? _watched;
  bool _starting = false;
  late final QuranAudioHost _host = ref.read(quranAudioHostProvider);

  @override
  void initState() {
    super.initState();
    unawaited(_loadPoint());
    _host.controllerListenable.addListener(_onController);
    _onController();
  }

  @override
  void dispose() {
    _host.controllerListenable.removeListener(_onController);
    _watched?.removeListener(_onPlayer);
    super.dispose();
  }

  void _onController() {
    final c = _host.current;
    if (identical(c, _watched)) return;
    _watched?.removeListener(_onPlayer);
    _watched = c;
    c?.addListener(_onPlayer);
  }

  /// Where it stopped is read again when the player stops or pauses.
  void _onPlayer() {
    final s = _watched?.value.status;
    if (s != _lastStatus &&
        (s == QuranAudioStatus.paused ||
            s == QuranAudioStatus.ended ||
            s == QuranAudioStatus.idle)) {
      unawaited(_loadPoint());
    }
    _lastStatus = s;
  }

  Future<void> _loadPoint() async {
    final store = ref.read(quranPlaylistPlayerProvider).resumeStore;
    // Saves run a moment behind the player.
    final point = await store?.pointOf(
      widget.id,
      ref.read(quranAccountKeyProvider),
    );
    if (mounted) setState(() => _point = point);
  }

  Future<void> _play(
    QuranPlaylist p, {
    int? entryIndex,
    bool fromStart = false,
  }) async {
    if (_starting) return;
    setState(() => _starting = true);
    try {
      await quranPlaylistPlay(
        context,
        ref,
        p,
        entryIndex: entryIndex,
        fromStart: fromStart,
      );
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _add(QuranPlaylist p) async {
    final l10n = AppLocalizations.of(context);
    final store = ref.read(quranPlaylistStoreProvider);
    final last = p.entries.isEmpty ? null : p.entries.last;
    final saved = await showQuranPlaylistEntrySheet(
      context,
      surah: last?.end.surah,
      save: (target) => store.addEntry(p.id, target),
    );
    if (saved == true && mounted) {
      quranPlaylistSnack(context, l10n.quranPlaylistItemAdded(p.name));
    }
  }

  Future<void> _edit(QuranPlaylist p, QuranPlaylistEntry e) async {
    final store = ref.read(quranPlaylistStoreProvider);
    await showQuranPlaylistEntrySheet(
      context,
      editing: e,
      save: (target) => store.editEntry(p.id, e.id, target),
    );
  }

  Future<void> _remove(QuranPlaylist p, QuranPlaylistEntry e) async {
    final l10n = AppLocalizations.of(context);
    final store = ref.read(quranPlaylistStoreProvider);
    final removed = await quranPlaylistRun(
      context,
      () => store.removeEntry(p.id, e.id),
    );
    if (removed == null || !mounted) return;
    quranPlaylistSnack(
      context,
      l10n.quranPlaylistItemRemoved,
      action: SnackBarAction(
        label: l10n.quranFindUndo,
        onPressed: () => unawaited(
          store
              .restoreEntry(p.id, removed.$1, removed.$2)
              .then((_) {}, onError: (_) {}),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Signed in after the page opened (a cold start): read it again.
    ref.listen(quranAccountKeyProvider, (_, _) => unawaited(_loadPoint()));
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final async = ref.watch(quranPlaylistsProvider);
    final data = ref.watch(quranDataProvider).value;
    final p = async.value?.where((x) => x.id == widget.id).firstOrNull;
    final bottom = kIamBottomNavHeight + kIamFabNavGap + AppSpacing.lg;

    Widget page(Widget child, {List<Widget> actions = const []}) => Scaffold(
      backgroundColor: tokens.pageBackground,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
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
                    icon: Icon(
                      Icons.arrow_back_rounded,
                      color: tokens.quranInk,
                    ),
                  ),
                  const Spacer(),
                  ...actions,
                ],
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );

    if (p == null || data == null) {
      if (async.isLoading || data == null) {
        return page(const Center(child: CircularProgressIndicator()));
      }
      // Deleted (here, on another phone, or another account).
      return page(
        Padding(
          padding: EdgeInsets.all(tokens.pagePadding),
          child: QuranStateCard(
            icon: Icons.queue_music_rounded,
            title: l10n.quranPlaylistDeleted,
            actionLabel: l10n.quranPlaylistsTitle,
            onAction: () => Navigator.of(context).maybePop(),
          ),
        ),
      );
    }

    return page(
      actions: [
        QuranPlaylistMenu(
          playlist: p,
          onDeleted: () => Navigator.of(context).maybePop(),
        ),
      ],
      QuranAudioStateBuilder(
        builder: (context, state) {
          final mine = quranPlayingPlaylistId(state) == p.id ? state : null;
          final progress = mine == null ? null : quranPlaylistProgress(mine);
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  tokens.pagePadding,
                  AppSpacing.xs,
                  tokens.pagePadding,
                  0,
                ),
                sliver: SliverList.list(
                  children: [
                    _Hero(
                      playlist: p,
                      data: data,
                      state: mine,
                      point: _point,
                      starting: _starting,
                      onPlay: () {
                        final c = ref.read(quranAudioHostProvider).current;
                        if (mine != null &&
                            mine.status != QuranAudioStatus.ended &&
                            c != null) {
                          unawaited(c.playPause());
                        } else {
                          unawaited(_play(p));
                        }
                      },
                      onFromStart: () => unawaited(_play(p, fromStart: true)),
                      onSettings: () =>
                          unawaited(showQuranPlaylistSettingsSheet(context, p)),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (p.entries.isNotEmpty) ...[
                      QuranPlaylistOfflineCard(playlist: p),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.quranPlaylistItems,
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          key: const Key('playlist-add-item'),
                          onPressed: () => unawaited(_add(p)),
                          icon: Icon(Icons.add_rounded, color: tokens.quranInk),
                          label: Text(
                            l10n.quranPlaylistAddItem,
                            style: TextStyle(
                              color: tokens.quranInk,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (p.entries.isEmpty)
                      QuranStateCard(
                        key: const Key('playlist-no-items'),
                        icon: Icons.playlist_add_rounded,
                        title: l10n.quranPlaylistNoItems,
                        body: l10n.quranPlaylistNoItemsBody,
                        actionLabel: l10n.quranPlaylistAddItem,
                        onAction: () => unawaited(_add(p)),
                      ),
                  ],
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  tokens.pagePadding,
                  0,
                  tokens.pagePadding,
                  bottom,
                ),
                sliver: SliverReorderableList(
                  itemCount: p.entries.length,
                  onReorder: (from, to) => unawaited(
                    quranPlaylistRun(
                      context,
                      () => ref
                          .read(quranPlaylistStoreProvider)
                          .moveEntry(p.id, from, to > from ? to - 1 : to),
                    ),
                  ),
                  itemBuilder: (context, i) {
                    final e = p.entries[i];
                    return Padding(
                      key: ValueKey(e.id),
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: _EntryRow(
                        index: i,
                        entry: e,
                        data: data,
                        playing: progress?.entry.id == e.id,
                        onTap: () => unawaited(_play(p, entryIndex: i)),
                        onEdit: e.start.surah == e.end.surah
                            ? () => unawaited(_edit(p, e))
                            : null,
                        onRemove: () => unawaited(_remove(p, e)),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The top card: tile, name, counts, settings, reciter, and the one big
/// button.
class _Hero extends ConsumerWidget {
  const _Hero({
    required this.playlist,
    required this.data,
    required this.state,
    required this.point,
    required this.starting,
    required this.onPlay,
    required this.onFromStart,
    required this.onSettings,
  });

  final QuranPlaylist playlist;
  final QuranData data;
  final QuranAudioState? state;
  final QuranPlaylistResumePoint? point;
  final bool starting;
  final VoidCallback onPlay;

  /// "শুরু থেকে শুনুন" beside "অংশ N থেকে চালিয়ে যান".
  final VoidCallback onFromStart;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final p = playlist;
    final chips = quranPlaylistSettingChips(context, p.listening);
    final s = state;
    final active =
        s != null &&
        (s.status == QuranAudioStatus.playing ||
            s.status == QuranAudioStatus.buffering ||
            s.status == QuranAudioStatus.loading);
    final resumable =
        s == null &&
        point != null &&
        !point!.finished &&
        p.entries.any((e) => e.id == point!.entryId);
    final label = s != null && s.status != QuranAudioStatus.ended
        ? (active ? l10n.quranListenPause : l10n.quranListenResume)
        : resumable
        ? l10n.quranPlaylistContinueFrom(
            context.qn(p.entries.indexWhere((e) => e.id == point!.entryId) + 1),
          )
        : l10n.quranPlaylistPlay;
    final progress = s == null ? null : quranPlaylistProgress(s);
    final reciter = p.reciterId == null
        ? null
        : quranReciterName(context, p.reciterId!);

    return Container(
      key: const Key('playlist-hero'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: tokens.quranSoft,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              QuranPlaylistTile(size: 64, playing: s != null),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      key: const Key('playlist-title'),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    Text(
                      p.entries.isEmpty
                          ? l10n.quranPlaylistNoItems
                          : quranPlaylistMetaLine(context, p, data),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (progress != null) ...[
            Text(
              '${l10n.quranPlaylistPlayingNow} · '
              '${quranPlaylistEntryTitle(context, p.entries.where((e) => e.id == progress.entry.id).firstOrNull ?? p.entries.first)}'
              '${progress.ayahInEntry == null ? '' : ' · ${l10n.quranAyahNumberLabel(context.qn(s!.clip!.ref.ayah))}'}',
              key: const Key('playlist-now'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tokens.quranInk,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: progress.ayahCount == 0
                    ? 0
                    : ((progress.ayahOccurrence ?? 0) / progress.ayahCount)
                          .clamp(0.0, 1.0),
                minHeight: 6,
                color: tokens.quranAccent,
                backgroundColor: tokens.borderColor,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Material(
            color: tokens.cardBackground,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              key: const Key('playlist-settings'),
              borderRadius: BorderRadius.circular(16),
              onTap: onSettings,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    Icon(Icons.tune_rounded, color: tokens.quranInk),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.quranPlaylistSettings,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (chips.isEmpty)
                            Text(
                              l10n.quranPlaylistSettingsNone,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: tokens.textSecondary,
                              ),
                            )
                          else ...[
                            const SizedBox(height: AppSpacing.xs),
                            QuranPlaylistChips(labels: chips),
                          ],
                          if (reciter != null) ...[
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              '${l10n.quranPlaylistReciter}: $reciter',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: tokens.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: tokens.quranInk),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            key: const Key('playlist-play'),
            onPressed: p.entries.isEmpty || starting ? null : onPlay,
            style: FilledButton.styleFrom(
              backgroundColor: tokens.quranAccent,
              foregroundColor: tokens.quranOnAccent,
              disabledBackgroundColor: tokens.progressTrack,
              disabledForegroundColor: tokens.textMuted,
              minimumSize: const Size.fromHeight(56),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: starting
                ? SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: tokens.quranOnAccent,
                    ),
                  )
                : Icon(
                    active ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 28,
                  ),
            label: Text(
              label,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: p.entries.isEmpty
                    ? tokens.textMuted
                    : tokens.quranOnAccent,
              ),
            ),
          ),
          if (resumable) ...[
            const SizedBox(height: AppSpacing.sm),
            TextButton.icon(
              key: const Key('playlist-play-start'),
              onPressed: starting ? null : onFromStart,
              style: TextButton.styleFrom(
                foregroundColor: tokens.quranInk,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(Icons.replay_rounded),
              label: Text(
                l10n.quranPlaylistPlayFromStart,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: tokens.quranInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One item: its place, surah, what of it, ⋯ and the drag handle.
class _EntryRow extends StatelessWidget {
  const _EntryRow({
    required this.index,
    required this.entry,
    required this.data,
    required this.playing,
    required this.onTap,
    required this.onEdit,
    required this.onRemove,
  });

  final int index;
  final QuranPlaylistEntry entry;
  final QuranData data;
  final bool playing;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Material(
      color: playing ? tokens.quranSoft : tokens.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: playing ? tokens.quranAccent : tokens.borderColor,
        ),
      ),
      child: InkWell(
        key: Key('playlist-entry-$index'),
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.md,
              AppSpacing.xs,
              0,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                QuranStarBadge(
                  label: context.qn(entry.start.surah),
                  color: tokens.quranInk,
                  size: 40,
                  textStyle: theme.textTheme.labelMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        quranPlaylistEntryTitle(context, entry),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        quranPlaylistEntrySubtitle(context, entry, data),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (playing)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                    ),
                    child: Icon(
                      Icons.graphic_eq_rounded,
                      color: tokens.quranInk,
                      semanticLabel: l10n.quranPlaylistPlayingNow,
                    ),
                  ),
                PopupMenuButton<String>(
                  key: Key('playlist-entry-menu-$index'),
                  tooltip: l10n.quranPlaylistManage,
                  icon: Icon(
                    Icons.more_horiz_rounded,
                    color: tokens.textPrimary,
                  ),
                  onSelected: (a) => switch (a) {
                    'play' => onTap(),
                    'edit' => onEdit?.call(),
                    _ => onRemove(),
                  },
                  itemBuilder: (_) => [
                    _item(
                      context,
                      'play',
                      Icons.play_arrow_rounded,
                      l10n.quranPlaylistPlayFromHere,
                    ),
                    if (onEdit != null)
                      _item(
                        context,
                        'edit',
                        Icons.edit_outlined,
                        l10n.quranPlaylistEditItem,
                      ),
                    _item(
                      context,
                      'remove',
                      Icons.remove_circle_outline_rounded,
                      l10n.quranPlaylistRemoveItem,
                      danger: true,
                    ),
                  ],
                ),
                ReorderableDragStartListener(
                  index: index,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Icon(
                      Icons.drag_indicator_rounded,
                      color: tokens.textSecondary,
                      semanticLabel: l10n.quranReorderHint,
                    ),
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

PopupMenuItem<String> _item(
  BuildContext context,
  String value,
  IconData icon,
  String label, {
  bool danger = false,
}) {
  final tokens = context.tokens;
  return PopupMenuItem(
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
}

/// A playlist's ⋯: rename, make a copy, delete (asks first, can be
/// undone).
class QuranPlaylistMenu extends ConsumerWidget {
  const QuranPlaylistMenu({required this.playlist, this.onDeleted, super.key});

  final QuranPlaylist playlist;

  /// After deleting (the playlist's own page closes).
  final VoidCallback? onDeleted;

  Future<void> _select(BuildContext context, WidgetRef ref, String a) async {
    final l10n = AppLocalizations.of(context);
    final store = ref.read(quranPlaylistStoreProvider);
    final p = playlist;
    switch (a) {
      case 'rename':
        await showQuranPlaylistNameDialog<QuranPlaylist>(
          context,
          title: l10n.quranPlaylistRename,
          action: l10n.save,
          initial: p.name,
          save: (name) => store.renamePlaylist(p.id, name),
        );
      case 'copy':
        final copy = await quranPlaylistRun(
          context,
          () => store.duplicatePlaylist(p.id),
        );
        if (copy != null && context.mounted) {
          quranPlaylistSnack(context, l10n.quranPlaylistCreated(copy.name));
        }
      case 'delete':
        if (!await quranConfirmDeletePlaylist(context, p) || !context.mounted) {
          return;
        }
        final messenger = ScaffoldMessenger.of(context);
        final removed = await quranPlaylistRun(
          context,
          () => store.deletePlaylist(p.id),
        );
        if (removed == null) return;
        onDeleted?.call();
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(l10n.quranPlaylistDeleted),
              action: SnackBarAction(
                label: l10n.quranFindUndo,
                onPressed: () => unawaited(
                  store
                      .restorePlaylist(removed.$1, removed.$2)
                      .then((_) {}, onError: (_) {}),
                ),
              ),
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    return PopupMenuButton<String>(
      key: Key('playlist-menu-${playlist.id}'),
      tooltip: l10n.quranPlaylistManage,
      icon: Icon(Icons.more_horiz_rounded, color: tokens.textPrimary),
      onSelected: (a) => unawaited(_select(context, ref, a)),
      itemBuilder: (_) => [
        _item(context, 'rename', Icons.edit_outlined, l10n.quranPlaylistRename),
        _item(context, 'copy', Icons.copy_rounded, l10n.quranPlaylistDuplicate),
        _item(
          context,
          'delete',
          Icons.delete_outline_rounded,
          l10n.quranPlaylistDelete,
          danger: true,
        ),
      ],
    );
  }
}
