import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../data/quran_reader_store.dart';
import '../../domain/quran_collections.dart';
import '../../domain/quran_models.dart';
import '../quran_l10n.dart';
import '../quran_note_editor_screen.dart';
import 'quran_collection_look.dart';
import 'quran_collection_sheet.dart';
import 'quran_look.dart';
import 'quran_reminder_sheet.dart';

/// How long the "বুকমার্ক করা হয়েছে" bar stays (screen 01).
const quranBookmarkBarDuration = Duration(seconds: 5);

/// Screen 01, the bookmark button anywhere in the Quran: an ayah not yet
/// saved is bookmarked at once (a light haptic, the "বুকমার্ক করা হয়েছে"
/// bar with "কালেকশনে রাখুন"); a saved one opens its small management
/// sheet, so a stray tap never removes a bookmark. [lift] raises the bar
/// above a floating bar of the screen (the reader's ayah bar).
Future<void> quranBookmarkTap(
  BuildContext context,
  WidgetRef ref,
  QuranRef ayah, {
  double lift = 0,
}) async {
  final bookmarks = ref.read(quranBookmarksProvider).value ?? const [];
  if (bookmarks.any((b) => b.ref == ayah)) {
    await showQuranBookmarkManage(context, ayah);
    return;
  }
  HapticFeedback.lightImpact();
  await ref.read(quranReaderStoreProvider).addBookmark(ayah);
  if (context.mounted) showQuranBookmarkSaved(context, ayah, lift: lift);
}

/// The bar under the page after a bookmark: "বুকমার্ক করা হয়েছে", the
/// ayah, and "কালেকশনে রাখুন". It goes by itself after five seconds.
void showQuranBookmarkSaved(
  BuildContext context,
  QuranRef ayah, {
  double lift = 0,
}) {
  final l10n = AppLocalizations.of(context);
  final tokens = context.tokens;
  final theme = Theme.of(context);
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: quranBookmarkBarDuration,
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg + lift,
        ),
        backgroundColor: tokens.elevatedCardBackground,
        elevation: 2,
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.sm,
          AppSpacing.sm,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(color: tokens.quranAccent.withValues(alpha: 0.45)),
        ),
        content: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: tokens.quranAccent,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_rounded,
                size: 20,
                color: tokens.quranOnAccent,
              ),
            ),
            Container(
              width: 1,
              height: 36,
              margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              color: tokens.borderColor,
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.quranBookmarkAdded,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    quranShortAyahLabel(context, ayah),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            FilledButton(
              onPressed: () {
                messenger.hideCurrentSnackBar();
                showQuranCollectionPicker(context, ayah);
              },
              style: FilledButton.styleFrom(
                backgroundColor: tokens.quranAccent,
                foregroundColor: tokens.quranOnAccent,
                minimumSize: const Size(48, 44),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
              child: Text(
                l10n.quranAddToCollection,
                maxLines: 1,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
}

/// The small sheet a saved ayah's bookmark button opens: change its
/// collections or remove the bookmark (after asking).
Future<void> showQuranBookmarkManage(BuildContext context, QuranRef ayah) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _ManageSheet(parentContext: context, ayah: ayah),
  );
}

class _ManageSheet extends ConsumerWidget {
  const _ManageSheet({required this.parentContext, required this.ayah});

  final BuildContext parentContext;
  final QuranRef ayah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final collections = quranCollectionsOf(
      ref.watch(quranCollectionsProvider).value ?? const [],
      ayah,
    );
    final hasNote =
        ref.watch(quranNotesProvider).value?.any((n) => n.ref == ayah) ?? false;

    void close() => Navigator.of(context).pop();

    Widget row(
      IconData icon,
      String label,
      VoidCallback onTap, {
      bool danger = false,
    }) => ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      minTileHeight: 56,
      leading: Icon(icon, color: danger ? tokens.dangerColor : tokens.quranInk),
      title: Text(
        label,
        style: theme.textTheme.titleSmall?.copyWith(
          color: danger ? tokens.dangerColor : tokens.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: danger
          ? null
          : Icon(Icons.chevron_right_rounded, color: tokens.textSecondary),
      onTap: onTap,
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
              AppSpacing.xs,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: tokens.quranSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.bookmark_rounded, color: tokens.quranInk),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    quranShortAyahLabel(context, ayah),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l10n.close,
                  onPressed: close,
                  icon: Icon(Icons.close_rounded, color: tokens.quranInk),
                ),
              ],
            ),
          ),
          if (collections.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final c in collections)
                    QuranCollectionTag(
                      label: c.name,
                      icon: c.icon,
                      color: c.color,
                    ),
                ],
              ),
            ),
          Divider(color: tokens.borderColor, height: 1),
          row(Icons.folder_outlined, l10n.quranChangeCollections, () {
            close();
            showQuranCollectionPicker(parentContext, ayah);
          }),
          Divider(color: tokens.borderColor, height: 1, indent: AppSpacing.lg),
          row(
            hasNote ? Icons.sticky_note_2_outlined : Icons.edit_note_rounded,
            hasNote ? l10n.quranEditNote : l10n.quranWriteNote,
            () {
              close();
              openQuranNoteEditor(parentContext, ayah);
            },
          ),
          Divider(color: tokens.borderColor, height: 1, indent: AppSpacing.lg),
          row(Icons.notifications_none_rounded, l10n.quranSetReminder, () {
            close();
            showQuranReminderSheet(parentContext, ayah);
          }),
          Divider(color: tokens.borderColor, height: 1, indent: AppSpacing.lg),
          row(Icons.bookmark_remove_outlined, l10n.quranBookmarkRemove, () {
            close();
            quranConfirmRemoveBookmark(parentContext, ref, ayah);
          }, danger: true),
        ],
      ),
    );
  }
}

/// Asks first, then removes the bookmark (and the ayah from its
/// collections), with "ফিরিয়ে আনুন" to put it all back.
Future<bool> quranConfirmRemoveBookmark(
  BuildContext context,
  WidgetRef ref,
  QuranRef ayah,
) async {
  final l10n = AppLocalizations.of(context);
  final tokens = context.tokens;
  final inCollections = quranCollectionsOf(
    ref.read(quranCollectionsProvider).value ?? const [],
    ayah,
  ).length;
  final ok = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.quranBookmarkRemoveTitle),
      content: Text(
        [
          l10n.quranBookmarkRemoveBody(quranShortAyahLabel(context, ayah)),
          if (inCollections > 0)
            l10n.quranBookmarkRemoveCollections(context.qn(inCollections)),
        ].join(' '),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: TextButton.styleFrom(foregroundColor: tokens.dangerColor),
          child: Text(l10n.quranRemove),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return false;
  final store = ref.read(quranReaderStoreProvider);
  final removed = await store.removeBookmark(ayah);
  if (!context.mounted) return true;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(l10n.quranBookmarkRemoved),
        action: removed == null
            ? null
            : SnackBarAction(
                label: l10n.quranFindUndo,
                onPressed: () => store.restoreBookmark(removed),
              ),
      ),
    );
  return true;
}
