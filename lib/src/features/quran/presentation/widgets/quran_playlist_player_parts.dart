import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../data/quran_audio_player.dart';
import '../../data/quran_playlist_player.dart';
import '../../data/quran_repository.dart';
import '../../domain/quran_audio.dart';
import '../../domain/quran_models.dart';
import '../quran_audio_ui_common.dart';
import '../quran_l10n.dart';
import 'quran_look.dart';
import 'quran_star_badge.dart';

/// The players' pieces for a playlist, a collection or bookmarks played
/// in order (Playlist Phase 06).

/// The queue's name: a saved playlist's own, else what it came from (a
/// collection's name is never shown, as on the lock screen).
String quranQueueTitle(BuildContext context, QuranAudioQueue q) {
  final l10n = AppLocalizations.of(context);
  return switch (q.source) {
    QuranAudioQueueSource.playlist => q.name,
    QuranAudioQueueSource.collection => l10n.quranPlayerFromCollection,
    QuranAudioQueueSource.bookmarks => l10n.quranPlayerFromBookmarks,
  };
}

/// An entry's words: its surah (or "from – to") and what of it.
({String title, String subtitle}) quranQueueEntryWords(
  BuildContext context,
  QuranAudioQueueEntry e,
  QuranData? data,
) {
  final l10n = AppLocalizations.of(context);
  final r = e.range;
  final title = r.isOneSurah
      ? context.surahName(r.start.surah)
      : context.rangeLabel(r);
  final whole =
      data != null &&
      r.isOneSurah &&
      r.start.ayah == 1 &&
      r.end.ayah == data.surah(r.start.surah).ayahCount;
  final subtitle = whole
      ? '${l10n.quranListenWholeSurah} · '
            '${l10n.quranAyahCount(context.qn(e.ayahCount))}'
      : r.isOneSurah
      ? quranAyahsLabel(context, r)
      : l10n.quranAyahCount(context.qn(e.ayahCount));
  return (title: title, subtitle: subtitle);
}

/// "‹ আগের অংশ · অংশ ২/৭ · পরের অংশ ›" under a playlist's controls.
class QuranPlaylistEntryNav extends StatelessWidget {
  const QuranPlaylistEntryNav({
    required this.controller,
    required this.state,
    super.key,
  });

  final QuranAudioController controller;
  final QuranAudioState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final p = quranPlaylistProgress(state);
    if (p == null) return const SizedBox.shrink();
    final first = p.entryIndex == 0;
    final last = p.entryIndex >= p.entryCount - 1;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const Key('audio-player-previous-item'),
                onPressed: first
                    ? null
                    : () => unawaited(controller.previousEntry()),
                style: TextButton.styleFrom(
                  foregroundColor: tokens.quranInk,
                  disabledForegroundColor: tokens.textMuted,
                  minimumSize: const Size(48, 48),
                ),
                icon: const Icon(Icons.chevron_left_rounded),
                label: Text(l10n.quranPlayerPreviousItem),
              ),
            ),
          ),
          Text(
            l10n.quranPlayerPlaylistItem(
              context.qn(p.entryIndex + 1),
              context.qn(p.entryCount),
            ),
            key: const Key('audio-player-item'),
            style: theme.textTheme.labelLarge?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                key: const Key('audio-player-next-item'),
                onPressed: last
                    ? null
                    : () => unawaited(controller.nextEntry()),
                style: TextButton.styleFrom(
                  foregroundColor: tokens.quranInk,
                  disabledForegroundColor: tokens.textMuted,
                  minimumSize: const Size(48, 48),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(child: Text(l10n.quranPlayerNextItem)),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The items of the queue playing; the one playing marked; a tap plays
/// from that item.
Future<void> showQuranPlaylistItemsSheet(
  BuildContext context, {
  required QuranAudioController controller,
}) => showAppBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  backgroundColor: context.tokens.pageBackground,
  builder: (_) => _ItemsSheet(controller: controller),
);

class _ItemsSheet extends ConsumerWidget {
  const _ItemsSheet({required this.controller});

  final QuranAudioController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final data = ref.watch(quranDataProvider).value;
    return ValueListenableBuilder<QuranAudioState>(
      valueListenable: controller,
      builder: (context, state, _) {
        final queue = state.plan?.queue;
        if (queue == null) return const SizedBox.shrink();
        final now = quranPlaylistProgress(state)?.entryIndex;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            tokens.pagePadding,
            0,
            tokens.pagePadding,
            AppSpacing.lg,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.75,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  quranQueueTitle(context, queue),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  l10n.quranPlayerItemsTitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Flexible(
                  child: ListView.separated(
                    key: const Key('audio-items-list'),
                    shrinkWrap: true,
                    itemCount: queue.entries.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, i) {
                      final e = queue.entries[i];
                      final w = quranQueueEntryWords(context, e, data);
                      final playing = i == now;
                      return Material(
                        color: playing
                            ? tokens.quranSoft
                            : tokens.cardBackground,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: playing
                                ? tokens.quranAccent
                                : tokens.borderColor,
                          ),
                        ),
                        child: InkWell(
                          key: Key('audio-item-$i'),
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            unawaited(controller.jumpTo(e.firstClip));
                            Navigator.of(context).pop();
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Row(
                              children: [
                                QuranStarBadge(
                                  label: context.qn(i + 1),
                                  color: tokens.quranInk,
                                  size: 36,
                                  textStyle: theme.textTheme.labelMedium
                                      ?.copyWith(
                                        color: tokens.textPrimary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        w.title,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              color: tokens.textPrimary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      Text(
                                        w.subtitle,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: tokens.textSecondary,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (playing)
                                  Icon(
                                    Icons.graphic_eq_rounded,
                                    color: tokens.quranInk,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
