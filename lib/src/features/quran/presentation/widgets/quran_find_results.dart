import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../domain/quran_find.dart';
import '../../domain/quran_models.dart';
import '../quran_l10n.dart';
import 'quran_ayah_view.dart';
import 'quran_look.dart';

/// A section's title with its count beside it, lighter ("অনুবাদে মিল
/// ১২৩টি").
class QuranFindSectionTitle extends StatelessWidget {
  const QuranFindSectionTitle({
    required this.title,
    this.count,
    this.padding,
    this.trailing,
    super.key,
  });

  final String title;
  final String? count;
  final EdgeInsetsGeometry? padding;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Padding(
      padding:
          padding ??
          EdgeInsets.fromLTRB(
            tokens.pagePadding,
            AppSpacing.lg,
            tokens.pagePadding,
            AppSpacing.sm,
          ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Wrap(
              spacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (count != null)
                  Text(
                    count!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// [text] with the [marks] drawn on a soft tint; "…" where it was cut.
class QuranHighlightedText extends StatelessWidget {
  const QuranHighlightedText({
    required this.text,
    required this.marks,
    this.cutStart = false,
    this.cutEnd = false,
    this.style,
    this.maxLines,
    this.locale,
    super.key,
  });

  final String text;
  final List<(int, int)> marks;
  final bool cutStart;
  final bool cutEnd;
  final TextStyle? style;
  final int? maxLines;
  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final mark = TextStyle(
      backgroundColor: tokens.quranSoft,
      color: tokens.quranInk,
      fontWeight: FontWeight.w700,
    );
    final spans = <InlineSpan>[if (cutStart) const TextSpan(text: '…')];
    var at = 0;
    for (final (s, e) in marks) {
      if (s < at || e > text.length) continue;
      if (s > at) spans.add(TextSpan(text: text.substring(at, s)));
      spans.add(TextSpan(text: text.substring(s, e), style: mark));
      at = e;
    }
    if (at < text.length) spans.add(TextSpan(text: text.substring(at)));
    if (cutEnd) spans.add(const TextSpan(text: '…'));
    return Text.rich(
      TextSpan(children: spans),
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      locale: locale,
      style: style,
    );
  }
}

/// One ayah found: "আল-বাকারা · আয়াত ৪৫" with a bookmark, its Arabic,
/// a part of the translation with the words marked, and "পুরো আয়াত
/// পড়ুন →". The whole card opens the ayah; the bookmark works on its own.
class QuranAyahResultCard extends StatelessWidget {
  const QuranAyahResultCard({
    required this.ref,
    required this.arabic,
    required this.look,
    required this.translation,
    required this.bookmarked,
    required this.onOpen,
    required this.onBookmark,
    this.words = const [],
    this.exact = false,
    this.translator,
    this.translationLocale,
    this.collecting = false,
    super.key,
  });

  /// Picking for a collection: the button adds (+) or shows a tick, and
  /// [bookmarked] means "in the collection".
  final bool collecting;

  final QuranRef ref;
  final String arabic;
  final QuranTextLook look;

  /// The translation as stored (tags taken out here), or empty.
  final String translation;
  final List<String> words;
  final bool exact;

  /// Shown under the translation when several translations are searched.
  final String? translator;
  final Locale? translationLocale;
  final bool bookmarked;
  final VoidCallback onOpen;
  final VoidCallback onBookmark;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final plain = translation
        .replaceAll(RegExp('<[^>]*>'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final marks = quranHighlightRanges(plain, words, exact: exact);
    final snippet = quranSnippet(plain, marks);
    final link = tokens.readableOn(tokens.quranAccent, tokens.cardBackground);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        tokens.pagePadding,
        0,
        tokens.pagePadding,
        AppSpacing.md,
      ),
      child: Material(
        color: tokens.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: tokens.borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.xs,
              AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.menu_book_outlined,
                      size: 22,
                      color: tokens.quranInk,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.quranFindAyahTitle(
                          context.surahName(ref.surah),
                          context.qn(ref.ayah),
                        ),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: collecting
                          ? (bookmarked
                                ? l10n.quranInCollection
                                : l10n.quranAddToCollection)
                          : bookmarked
                          ? l10n.quranBookmarkRemove
                          : l10n.quranBookmarkAdd,
                      onPressed: onBookmark,
                      icon: Icon(
                        collecting
                            ? (bookmarked
                                  ? Icons.check_circle_rounded
                                  : Icons.add_circle_outline_rounded)
                            : bookmarked
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        color: bookmarked
                            ? tokens.quranInk
                            : tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
                  child: Text(
                    look.display(arabic),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    style: look.style(tokens.textPrimary),
                  ),
                ),
                if (plain.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      end: AppSpacing.sm,
                    ),
                    child: QuranHighlightedText(
                      text: snippet.text,
                      marks: snippet.marks,
                      cutStart: snippet.cutStart,
                      cutEnd: snippet.cutEnd,
                      maxLines: 4,
                      locale: translationLocale,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: tokens.textPrimary,
                        height: 1.6,
                      ),
                    ),
                  ),
                ],
                if (translator != null)
                  Text(
                    translator!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Text(
                      l10n.quranFindReadWhole,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: link,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Icon(Icons.arrow_forward_rounded, size: 18, color: link),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
