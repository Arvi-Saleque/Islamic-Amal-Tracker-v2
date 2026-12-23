import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/navigation/premium_bottom_nav_bar.dart';
import '../data/quran_audio_player.dart';
import '../data/quran_audio_service.dart';
import '../data/quran_playlist_store.dart';
import '../data/quran_repository.dart';
import '../domain/quran_models.dart';
import '../domain/quran_playlist.dart';
import 'quran_l10n.dart';
import 'quran_playlist_screen.dart';
import 'widgets/quran_look.dart';
import 'widgets/quran_playlist_parts.dart';
import 'widgets/quran_state_views.dart';

/// Opens "আমার প্লেলিস্ট" inside the current tab (the bottom bar stays).
Future<void> openQuranPlaylists(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const QuranPlaylistsScreen()));

/// "আমার প্লেলিস্ট" (Playlist Phase 06, docs/notes/quran-playlist.md):
/// every playlist as a card (name, items, ayahs, about how long, its own
/// settings), ▶ on each, "নতুন প্লেলিস্ট", and each card's ⋯: rename,
/// make a copy, delete (asks first; nothing else is deleted, and it can
/// be undone).
class QuranPlaylistsScreen extends ConsumerWidget {
  const QuranPlaylistsScreen({super.key});

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final store = ref.read(quranPlaylistStoreProvider);
    final made = await showQuranPlaylistNameDialog<QuranPlaylist>(
      context,
      title: l10n.quranPlaylistNew,
      action: l10n.quranPlaylistNew,
      save: store.createPlaylist,
    );
    if (made == null || !context.mounted) return;
    quranPlaylistSnack(context, l10n.quranPlaylistCreated(made.name));
    await openQuranPlaylist(context, made.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final async = ref.watch(quranPlaylistsProvider);
    final data = ref.watch(quranDataProvider).value;
    final list = async.value ?? const <QuranPlaylist>[];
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
                  l10n.quranPlaylistsTitle,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  l10n.quranPlaylistsCount(context.qn(list.length)),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final newButton = Padding(
      padding: EdgeInsets.fromLTRB(
        tokens.pagePadding,
        AppSpacing.md,
        tokens.pagePadding,
        AppSpacing.md,
      ),
      child: OutlinedButton.icon(
        key: const Key('playlists-new'),
        onPressed: () => unawaited(_create(context, ref)),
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
        label: Text(l10n.quranPlaylistNew),
      ),
    );

    Widget body;
    if (async.isLoading && async.value == null) {
      body = const Center(child: CircularProgressIndicator());
    } else if (list.isEmpty) {
      body = ListView(
        padding: EdgeInsets.only(bottom: bottom),
        children: [
          Padding(
            padding: EdgeInsets.all(tokens.pagePadding),
            child: QuranStateCard(
              key: const Key('playlists-empty'),
              icon: Icons.queue_music_rounded,
              title: l10n.quranPlaylistsEmptyTitle,
              body: l10n.quranPlaylistsEmptyBody,
              actionLabel: l10n.quranPlaylistNew,
              onAction: () => unawaited(_create(context, ref)),
            ),
          ),
        ],
      );
    } else {
      body = QuranAudioStateBuilder(
        builder: (context, state) {
          final playing = quranPlayingPlaylistId(state);
          return ListView(
            padding: EdgeInsets.only(bottom: bottom),
            children: [
              newButton,
              for (final p in list)
                Padding(
                  key: ValueKey(p.id),
                  padding: EdgeInsets.fromLTRB(
                    tokens.pagePadding,
                    0,
                    tokens.pagePadding,
                    AppSpacing.md,
                  ),
                  child: QuranPlaylistCard(
                    playlist: p,
                    data: data,
                    playing: playing == p.id && state != null ? state : null,
                    onOpen: () => unawaited(openQuranPlaylist(context, p.id)),
                  ),
                ),
            ],
          );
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
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

/// A playlist on "আমার প্লেলিস্ট": its tile, name, ⋯, the counts, its
/// own settings and ▶ (⏸ while it plays).
class QuranPlaylistCard extends ConsumerWidget {
  const QuranPlaylistCard({
    required this.playlist,
    required this.data,
    required this.playing,
    required this.onOpen,
    super.key,
  });

  final QuranPlaylist playlist;
  final QuranData? data;

  /// The player's state while this playlist is in it.
  final QuranAudioState? playing;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final p = playlist;
    final chips = quranPlaylistSettingChips(context, p.listening);
    final s = playing;
    final isPlaying =
        s != null &&
        (s.status == QuranAudioStatus.playing ||
            s.status == QuranAudioStatus.buffering ||
            s.status == QuranAudioStatus.loading);
    return Material(
      color: tokens.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        side: BorderSide(
          color: s != null
              ? tokens.quranAccent
              : tokens.quranAccent.withValues(alpha: 0.3),
        ),
      ),
      child: InkWell(
        key: Key('playlist-card-${p.id}'),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              QuranPlaylistTile(playing: s != null),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      s != null
                          ? l10n.quranPlaylistPlayingNow
                          : p.entries.isEmpty
                          ? l10n.quranPlaylistNoItems
                          : quranPlaylistMetaLine(context, p, data),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: s != null
                            ? tokens.quranInk
                            : tokens.textSecondary,
                        fontWeight: s != null ? FontWeight.w600 : null,
                      ),
                    ),
                    if (chips.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      QuranPlaylistChips(labels: chips),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              if (p.entries.isNotEmpty)
                Tooltip(
                  message: isPlaying
                      ? l10n.quranListenPause
                      : l10n.quranPlaylistPlay,
                  child: Material(
                    key: Key('playlist-card-play-${p.id}'),
                    color: tokens.quranAccent,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () {
                        final c = ref.read(quranAudioHostProvider).current;
                        if (s != null && c != null) {
                          unawaited(c.playPause());
                        } else {
                          unawaited(quranPlaylistPlay(context, ref, p));
                        }
                      },
                      child: SizedBox.square(
                        dimension: 48,
                        child: Icon(
                          isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: tokens.quranOnAccent,
                          size: 28,
                        ),
                      ),
                    ),
                  ),
                ),
              QuranPlaylistMenu(playlist: p),
            ],
          ),
        ),
      ),
    );
  }
}
