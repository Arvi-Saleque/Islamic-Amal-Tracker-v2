import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../data/quran_reader_store.dart';
import '../../domain/quran_models.dart';
import '../quran_audio_entry.dart';
import '../quran_l10n.dart';
import 'quran_bookmark_actions.dart';
import 'quran_sheets.dart';
import 'quran_state_views.dart';

/// The user's bookmarks, newest first. Tap opens; the menu edits or
/// removes. [shrinkWrap] for use inside another scrolling list.
class QuranBookmarkList extends ConsumerWidget {
  const QuranBookmarkList({
    required this.onOpen,
    this.shrinkWrap = false,
    super.key,
  });

  final ValueChanged<QuranRef> onOpen;
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final bookmarks = ref.watch(quranBookmarksProvider).value ?? const [];

    if (bookmarks.isEmpty) {
      return Padding(
        padding: EdgeInsets.all(tokens.pagePadding),
        child: QuranStateCard(
          icon: Icons.bookmark_border_rounded,
          title: l10n.quranBookmarksEmptyTitle,
          body: l10n.quranBookmarksEmptyBody,
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
      padding: EdgeInsets.zero,
      itemCount: bookmarks.length,
      itemBuilder: (context, i) {
        final b = bookmarks[i];
        final color = quranBookmarkMark(tokens, b);
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          leading: Icon(Icons.bookmark_rounded, color: color),
          title: Text(
            b.label.isEmpty ? context.surahAyahLabel(b.ref) : b.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: b.label.isEmpty
              ? null
              : Text(context.surahAyahLabel(b.ref)),
          trailing: PopupMenuButton<String>(
            icon: Icon(Icons.more_vert_rounded, color: tokens.textSecondary),
            onSelected: (action) {
              if (action == 'listen') {
                unawaited(listenQuranAyah(context, b.ref));
              } else if (action == 'edit') {
                showQuranBookmarkEditor(context: context, bookmark: b);
              } else {
                quranConfirmRemoveBookmark(context, ref, b.ref);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'listen',
                child: Text(l10n.quranListenAyahOnly),
              ),
              PopupMenuItem(value: 'edit', child: Text(l10n.quranBookmarkEdit)),
              PopupMenuItem(
                value: 'remove',
                child: Text(l10n.quranBookmarkRemove),
              ),
            ],
          ),
          onTap: () => onOpen(b.ref),
        );
      },
    );
  }
}
