import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../data/quran_reader_store.dart';
import '../../domain/quran_models.dart';
import '../quran_l10n.dart';
import 'quran_sheets.dart';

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
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.bookmarks_outlined, size: 40, color: tokens.textMuted),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.quranBookmarksEmpty,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
            ),
          ],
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
        final color = quranBookmarkColor(tokens, b.color);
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
              if (action == 'edit') {
                showQuranBookmarkEditor(context: context, bookmark: b);
              } else {
                ref.read(quranReaderStoreProvider).removeBookmark(b.ref);
              }
            },
            itemBuilder: (_) => [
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
