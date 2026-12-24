import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../data/quran_download_store.dart';
import '../../data/quran_reader_store.dart';
import '../../data/quran_repository.dart';
import '../../data/quran_translation_repository.dart';
import '../../domain/quran_display.dart';
import '../../domain/quran_download.dart';
import '../../domain/quran_models.dart';
import '../../domain/quran_translation.dart';
import '../quran_downloads_screen.dart';
import '../quran_audio_entry.dart';
import 'quran_add_to_playlist_sheet.dart';
import '../quran_l10n.dart';
import '../quran_note_editor_screen.dart';
import '../quran_share_image.dart';
import 'quran_ayah_view.dart';
import 'quran_bookmark_actions.dart';
import 'quran_footnote_view.dart';
import 'quran_highlight_sheet.dart';
import 'quran_look.dart';
import 'quran_reader_parts.dart';
import 'quran_reminder_sheet.dart';
import 'quran_sheets.dart';
import 'quran_star_badge.dart';
import 'quran_tafsir_view.dart';
import 'quran_translation_view.dart';
import 'quran_word_view.dart';

/// The translation copy and share use: the reader's primary one, else
/// the app's default (loaded on demand).
QuranTranslation? quranPrimaryTranslation(WidgetRef ref) {
  final shown = ref.watch(quranShownTranslationsProvider);
  if (shown.isNotEmpty) return shown.first;
  final prefs =
      ref.watch(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
  final picked = prefs.pickedTranslationIds;
  final id = picked.isNotEmpty ? picked.first : quranTranslations.first.id;
  if (QuranTranslationInfo.byId(id) != null) {
    return ref.watch(quranTranslationProvider(id)).value;
  }
  return ref.watch(quranDownloadedTextProvider(id)).value;
}

/// What to copy or share of an ayah.
enum QuranCopyKind { arabic, meaning, both }

/// The text copied or shared: the Arabic and/or the meaning, the surah
/// and ayah, the translator (with QuranEnc's version and source) and
/// Tanzil's source line for the Arabic.
String quranAyahShareText(
  BuildContext context, {
  required QuranRef ayah,
  required String arabic,
  required QuranCopyKind kind,
  QuranTranslation? translation,
  int? index,
}) {
  final l10n = AppLocalizations.of(context);
  final parts = <String>[];
  final withArabic = kind != QuranCopyKind.meaning || translation == null;
  if (withArabic) parts.add(arabic);
  if (kind != QuranCopyKind.arabic && translation != null && index != null) {
    final text = translation
        .textAt(index)
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .trim();
    parts.add(
      '$text\n— ${quranTranslationCredit(context, translation.info, version: translation.version)}',
    );
  }
  parts.add(
    '${context.surahAyahLabel(ayah)} (${ayah.surah}:${ayah.ayah})'
    '${withArabic ? '\n${l10n.quranCopySource}' : ''}',
  );
  return parts.join('\n\n');
}

void _snack(BuildContext context, String message) {
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// The ayah's menu (three dots or a long press): copy, share, picture,
/// bookmark; then word meanings, tafsir and other translations, each for
/// this ayah only. The reader stays where it was.
Future<void> showQuranAyahMenu({
  required BuildContext context,
  required QuranRef ayah,
  required int index,
  required QuranTextLook look,
  QuranRange? range,
}) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _AyahMenu(
      parentContext: context,
      ayah: ayah,
      index: index,
      look: look,
      range: range,
    ),
  );
}

class _AyahMenu extends ConsumerWidget {
  const _AyahMenu({
    required this.parentContext,
    required this.ayah,
    required this.index,
    required this.look,
    this.range,
  });

  /// The range the reader has open (listening stops at its end).
  final QuranRange? range;

  /// The reader's context: sheets opened from here outlive this one.
  final BuildContext parentContext;
  final QuranRef ayah;
  final int index;
  final QuranTextLook look;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final data = ref.watch(quranDataProvider).value;
    final bookmarks = ref.watch(quranBookmarksProvider).value ?? const [];
    final bookmark = bookmarks.where((b) => b.ref == ayah).firstOrNull;
    final hasNote =
        ref.watch(quranNotesProvider).value?.any((n) => n.ref == ayah) ?? false;
    final translation = quranPrimaryTranslation(ref);
    final arabic = data?.textAt(index) ?? '';
    final title =
        '${context.surahName(ayah.surah)} • '
        '${l10n.quranAyahN(context.qn(ayah.ayah))}';

    void close() => Navigator.of(context).pop();

    Future<void> copy() async {
      final kind = await _pickCopyKind(
        context,
        hasMeaning: translation != null,
      );
      if (kind == null || !context.mounted) return;
      await Clipboard.setData(
        ClipboardData(
          text: quranAyahShareText(
            context,
            ayah: ayah,
            arabic: arabic,
            kind: kind,
            translation: translation,
            index: index,
          ),
        ),
      );
      if (!context.mounted) return;
      close();
      _snack(parentContext, l10n.quranCopied);
    }

    Future<void> share() async {
      final text = quranAyahShareText(
        context,
        ayah: ayah,
        arabic: arabic,
        kind: QuranCopyKind.both,
        translation: translation,
        index: index,
      );
      close();
      try {
        await SharePlus.instance.share(ShareParams(text: text));
      } catch (_) {
        if (parentContext.mounted) _snack(parentContext, l10n.quranShareFailed);
      }
    }

    // Screen 01's rules: a new bookmark at once (with its bar), a saved
    // one opens its management sheet.
    Future<void> toggleBookmark() async {
      close();
      await quranBookmarkTap(
        parentContext,
        ref,
        ayah,
        lift: quranAyahNavBarRoom,
      );
    }

    Widget quick(IconData icon, String label, VoidCallback onTap) => Expanded(
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: [
                Container(
                  height: 56,
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: tokens.quranSoft,
                    borderRadius: BorderRadius.circular(AppRadius.lg + 4),
                  ),
                  child: Icon(icon, color: tokens.quranInk, size: 26),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    Widget row(IconData icon, String label, VoidCallback onTap) => ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      leading: Icon(icon, color: tokens.quranInk),
      title: Text(
        label,
        style: theme.textTheme.titleSmall?.copyWith(
          color: tokens.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: Icon(Icons.chevron_right_rounded, color: tokens.textSecondary),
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
                QuranStarBadge(
                  label: context.qn(ayah.ayah),
                  color: tokens.quranInk,
                  size: 40,
                  textStyle: theme.textTheme.labelLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    title,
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                quick(Icons.copy_rounded, l10n.quranCopyShort, copy),
                quick(Icons.share_outlined, l10n.quranShare, share),
                quick(Icons.image_outlined, l10n.quranMakeImage, () {
                  close();
                  openQuranAyahImage(parentContext, ayah);
                }),
                quick(
                  bookmark == null
                      ? Icons.bookmark_border_rounded
                      : Icons.bookmark_rounded,
                  l10n.quranBookmark,
                  toggleBookmark,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Divider(color: tokens.borderColor, height: 1),
          row(Icons.headphones_rounded, l10n.quranListenFromHere, () {
            close();
            unawaited(listenQuranFrom(parentContext, ayah, range: range));
          }),
          Divider(color: tokens.borderColor, height: 1, indent: AppSpacing.lg),
          row(Icons.playlist_add_rounded, l10n.quranPlaylistAddTo, () {
            close();
            unawaited(showQuranAddAyahsToPlaylist(parentContext, [ayah]));
          }),
          Divider(color: tokens.borderColor, height: 1, indent: AppSpacing.lg),
          row(Icons.border_color_outlined, l10n.quranHighlightAction, () {
            close();
            showQuranHighlightSheet(parentContext, ayah);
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
          Divider(color: tokens.borderColor, height: 1),
          row(Icons.translate_rounded, l10n.quranWordByWordMode, () {
            close();
            showQuranWordMeanings(
              context: parentContext,
              body: data == null ? arabic : ayahDisplayParts(data, index).body,
              index: index,
              title: parentContext.surahAyahLabel(ayah),
              look: look,
            );
          }),
          Divider(color: tokens.borderColor, height: 1, indent: AppSpacing.lg),
          row(Icons.menu_book_outlined, l10n.quranReadTafsir, () {
            close();
            showQuranTafsir(
              context: parentContext,
              index: index,
              title: parentContext.surahAyahLabel(ayah),
            );
          }),
          Divider(color: tokens.borderColor, height: 1, indent: AppSpacing.lg),
          row(Icons.layers_outlined, l10n.quranOtherTranslations, () {
            close();
            showQuranOtherTranslations(
              context: parentContext,
              ayah: ayah,
              index: index,
            );
          }),
          if (bookmark != null) ...[
            Divider(
              color: tokens.borderColor,
              height: 1,
              indent: AppSpacing.lg,
            ),
            row(Icons.edit_outlined, l10n.quranBookmarkEdit, () {
              close();
              showQuranBookmarkEditor(
                context: parentContext,
                bookmark: bookmark,
              );
            }),
          ],
        ],
      ),
    );
  }
}

Future<QuranCopyKind?> _pickCopyKind(
  BuildContext context, {
  required bool hasMeaning,
}) async {
  if (!hasMeaning) return QuranCopyKind.arabic;
  final l10n = AppLocalizations.of(context);
  final tokens = context.tokens;
  return showAppBottomSheet<QuranCopyKind>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (sheetContext) => Padding(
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
              l10n.quranCopyWhat,
              style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          for (final (kind, label) in [
            (QuranCopyKind.both, l10n.quranCopyBoth),
            (QuranCopyKind.arabic, l10n.quranCopyArabic),
            (QuranCopyKind.meaning, l10n.quranCopyMeaning),
          ])
            ListTile(
              leading: Icon(Icons.copy_rounded, color: tokens.quranInk),
              title: Text(label),
              onTap: () => Navigator.of(sheetContext).pop(kind),
            ),
        ],
      ),
    ),
  );
}

/// The ayah in the translations the reader does not show (all of them
/// when it shows every one), without changing the reading settings.
Future<void> showQuranOtherTranslations({
  required BuildContext context,
  required QuranRef ayah,
  required int index,
}) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _OtherTranslations(ayah: ayah, index: index),
  );
}

class _OtherTranslations extends ConsumerWidget {
  const _OtherTranslations({required this.ayah, required this.index});

  final QuranRef ayah;
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final prefs =
        ref.watch(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
    final downloads = ref.watch(quranDownloadsProvider).value ?? const {};
    final shown = prefs.shownTranslationIds.toSet();
    final all = [
      ...quranTranslations,
      for (final item in quranDownloadTranslations)
        if (downloads[item.id] is QuranDownloaded) item.info,
    ];
    final others = all.where((t) => !shown.contains(t.id)).toList();
    final list = others.isEmpty ? all : others;
    final style = quranTranslationStyle(context, ref);
    final notDownloaded = quranDownloadTranslations
        .where((item) => downloads[item.id] is! QuranDownloaded)
        .length;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      minChildSize: 0.3,
      maxChildSize: 0.95,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        children: [
          Text(
            l10n.quranOtherTranslations,
            style: theme.textTheme.titleMedium?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            context.surahAyahLabel(ayah),
            style: theme.textTheme.labelMedium?.copyWith(
              color: tokens.quranInk,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.quranOtherTranslationsHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
            ),
          ),
          for (final info in list) ...[
            const SizedBox(height: AppSpacing.lg),
            switch (QuranTranslationInfo.byId(info.id) != null
                ? ref.watch(quranTranslationProvider(info.id))
                : ref.watch(quranDownloadedTextProvider(info.id))) {
              AsyncData(value: final t) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  QuranTranslationLabel(translation: t),
                  const SizedBox(height: AppSpacing.xs),
                  Text.rich(
                    quranRichText(t.textAt(index)),
                    locale: Locale(info.languageCode),
                    style: style,
                  ),
                  if (t.footnoteAt(index) != null)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: tokens.quranInk,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                        ),
                      ),
                      onPressed: () => showQuranFootnotes(
                        context: context,
                        translation: t,
                        index: index,
                      ),
                      icon: const Icon(Icons.subject_rounded, size: 18),
                      label: Text(
                        l10n.quranFootnotesShow(
                          context.qn(t.footnoteListAt(index).length),
                        ),
                      ),
                    ),
                ],
              ),
              AsyncError() => Text(
                l10n.quranLoadError,
                style: TextStyle(color: tokens.textSecondary),
              ),
              _ => const Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Center(child: CircularProgressIndicator()),
              ),
            },
          ],
          if (notDownloaded > 0) ...[
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                openQuranDownloads(context);
              },
              icon: const Icon(Icons.download_rounded),
              label: Text(l10n.quranFindMoreTranslations),
            ),
          ],
        ],
      ),
    );
  }
}
