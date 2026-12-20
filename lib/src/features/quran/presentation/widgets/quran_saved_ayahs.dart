import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../data/quran_reader_store.dart';
import '../../data/quran_repository.dart';
import '../../data/quran_translation_repository.dart';
import '../../domain/quran_models.dart';
import '../quran_l10n.dart';
import 'quran_look.dart';
import 'quran_sheets.dart';
import 'quran_state_views.dart';

/// The home's "বুকমার্ক" tab: "সংরক্ষিত আয়াত", one card per bookmark with
/// the ayah in Arabic, its meaning in the reader's first translation and
/// the day it was saved. Tap opens; ⋯ edits or removes.
class QuranSavedAyahs extends ConsumerWidget {
  const QuranSavedAyahs({required this.onOpen, super.key});

  final ValueChanged<QuranRef> onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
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
          Text(
            l10n.quranSavedAyahs,
            style: theme.textTheme.titleMedium?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final b in bookmarks)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _SavedAyahCard(bookmark: b, onOpen: () => onOpen(b.ref)),
            ),
        ],
      ),
    );
  }
}

class _SavedAyahCard extends ConsumerWidget {
  const _SavedAyahCard({required this.bookmark, required this.onOpen});

  final QuranBookmark bookmark;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final data = ref.watch(quranDataProvider).value;
    final translations = ref.watch(quranShownTranslationsProvider);
    final b = bookmark;
    final valid = data != null && data.isValid(b.ref);
    final arabic = valid ? data.text(b.ref) : null;
    final meaning = valid && translations.isNotEmpty
        ? translations.first.textAt(data.indexOf(b.ref))
        : null;
    final title =
        '${context.surahName(b.ref.surah)} · ${context.qn(b.ref.ayah)}';
    final locale = Localizations.localeOf(context).toLanguageTag();
    final saved = context.qn(DateFormat.yMMMMd(locale).format(b.createdAt));
    final showDate = b.createdAt.year > 2000;

    return Material(
      color: tokens.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: tokens.borderColor),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.xs,
            AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.bookmark_rounded,
                    color: quranBookmarkColor(tokens, b.color),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: MaterialLocalizations.of(context).showMenuTooltip,
                    icon: Icon(
                      Icons.more_horiz_rounded,
                      color: tokens.textSecondary,
                    ),
                    onSelected: (action) {
                      if (action == 'edit') {
                        showQuranBookmarkEditor(context: context, bookmark: b);
                      } else {
                        ref
                            .read(quranReaderStoreProvider)
                            .removeBookmark(b.ref);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text(l10n.quranBookmarkEdit),
                      ),
                      PopupMenuItem(
                        value: 'remove',
                        child: Text(l10n.quranBookmarkRemove),
                      ),
                    ],
                  ),
                ],
              ),
              if (b.label.isNotEmpty)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
                  child: Text(
                    b.label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tokens.quranInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              if (arabic != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
                  child: Text(
                    arabic,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Hafs',
                      fontFamilyFallback: const ['NotoNaskhArabic'],
                      fontSize: 24,
                      height: 1.8,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
              ],
              if (meaning != null && meaning.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
                  child: Text(
                    meaning.trim(),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tokens.textPrimary,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
              if (showDate) ...[
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 16,
                      color: tokens.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        l10n.quranSavedOn(saved),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
