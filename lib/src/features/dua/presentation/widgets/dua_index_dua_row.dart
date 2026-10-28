import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../models/dua_search_models.dart';
import '../../utils/dua_l10n_helper.dart';
import 'dua_highlight_text.dart';

/// A tappable row widget representing a single supplication (DuaEntry) in a book index.
/// Shows the entry title, repeat count, source reference, and mini status icons.
class DuaIndexDuaRow extends StatelessWidget {
  const DuaIndexDuaRow({
    required this.entry,
    required this.index,
    required this.categoryName,
    required this.isFavorite,
    required this.hasReminder,
    required this.accentColor,
    required this.onTap,
    this.searchQuery = '',
    this.searchMatch,
    super.key,
  });

  final DuaEntry entry;
  final int index;
  final String categoryName;
  final bool isFavorite;
  final bool hasReminder;
  final Color accentColor;
  final VoidCallback onTap;
  final String searchQuery;
  final DuaSearchMatch? searchMatch;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    // Format repeat count text
    final recommendedCount = _getRecommendedCount(entry.id);
    final countText = DuaL10nHelper.repeatCount(context, recommendedCount);
    final title =
        searchMatch?.matchedTexts[DuaMatchField.title] ??
        DuaL10nHelper.entryTitle(context, entry);
    final meaning =
        searchMatch?.matchedTexts[DuaMatchField.meaning] ??
        DuaL10nHelper.entryMeaning(context, entry);
    final metadata = DuaL10nHelper.metadataOf(entry);
    final bookId = metadata['book_id'] as String?;
    final bool isQuranic = bookId == 'quranic_dua' || bookId == 'quranic_msg';
    final transliteration = isQuranic
        ? ''
        : (searchMatch?.matchedTexts[DuaMatchField.transliteration] ??
              DuaL10nHelper.entryTransliteration(context, entry));
    final arabic =
        searchMatch?.matchedTexts[DuaMatchField.arabic] ?? entry.arabicText;
    final note =
        searchMatch?.matchedTexts[DuaMatchField.note] ??
        DuaL10nHelper.entryNote(context, entry);
    final sourceReference = DuaL10nHelper.withAyahPartLabel(
      context,
      entry,
      searchMatch?.matchedTexts[DuaMatchField.reference] ??
          DuaL10nHelper.entrySourceReference(context, entry),
    );
    final effectiveCategoryName =
        searchMatch?.matchedTexts[DuaMatchField.category] ?? categoryName;

    final matchedFields = searchMatch?.matchedFields ?? const <DuaMatchField>{};

    final bodyLargeStyle = textTheme.bodyLarge ?? const TextStyle();
    final bodySmallStyle = textTheme.bodySmall ?? const TextStyle();

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: accentColor.withValues(alpha: 0.08),
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Text(
            AppTimeFormatter.localizeDigits(
              '${index + 1}',
              DuaL10nHelper.isBangla(context) ? 'bn' : 'en',
            ),
            style: TextStyle(
              color: accentColor,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
      ),
      title: Row(
        children: [
          Expanded(
            child: DuaHighlightText(
              text: title,
              searchQuery:
                  searchMatch == null ||
                      matchedFields.contains(DuaMatchField.title)
                  ? searchQuery
                  : '',
              style: bodyLargeStyle.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 14.5,
              ),
              highlightStyle: bodyLargeStyle.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 14.5,
                backgroundColor: accentColor.withValues(alpha: 0.3),
              ),
            ),
          ),
          // Recommended count badge
          Container(
            margin: const EdgeInsets.only(left: 8),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: tokens.cardBackgroundSoft,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: tokens.borderColor),
            ),
            child: Text(
              countText,
              style: TextStyle(
                color: tokens.textSecondary,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (sourceReference.isNotEmpty)
                  Expanded(
                    child: DuaHighlightText(
                      text: sourceReference,
                      searchQuery:
                          searchMatch == null ||
                              matchedFields.contains(DuaMatchField.reference)
                          ? searchQuery
                          : '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: bodySmallStyle.copyWith(
                        color: tokens.textSecondary,
                        fontSize: 11,
                      ),
                      highlightStyle: bodySmallStyle.copyWith(
                        color: tokens.textSecondary,
                        fontSize: 11,
                        backgroundColor: accentColor.withValues(alpha: 0.3),
                      ),
                    ),
                  ),
                const SizedBox(width: 8),
                // Status Icons (Heart & Bell)
                if (isFavorite)
                  Icon(
                    Icons.favorite_rounded,
                    color: tokens.dangerColor,
                    size: 13,
                  ),
                if (isFavorite && hasReminder) const SizedBox(width: 4),
                if (hasReminder)
                  Icon(
                    Icons.notifications_active_rounded,
                    color: tokens.warning,
                    size: 13,
                  ),
              ],
            ),
            if (searchQuery.isNotEmpty && searchMatch != null) ...[
              if (matchedFields.contains(DuaMatchField.meaning) &&
                  meaning.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: DuaHighlightText(
                    text: meaning,
                    searchQuery: searchQuery,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: bodySmallStyle.copyWith(
                      color: tokens.textSecondary.withValues(alpha: 0.8),
                      fontSize: 11,
                    ),
                    highlightStyle: bodySmallStyle.copyWith(
                      color: tokens.textSecondary.withValues(alpha: 0.8),
                      fontSize: 11,
                      backgroundColor: accentColor.withValues(alpha: 0.3),
                    ),
                  ),
                )
              else if (matchedFields.contains(DuaMatchField.arabic) &&
                  arabic.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: DuaHighlightText(
                    text: arabic,
                    searchQuery: searchQuery,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textDirection: TextDirection.rtl,
                    style: bodySmallStyle.copyWith(
                      color: tokens.textSecondary.withValues(alpha: 0.8),
                      fontSize: 13,
                    ),
                    highlightStyle: bodySmallStyle.copyWith(
                      color: tokens.textSecondary.withValues(alpha: 0.8),
                      fontSize: 13,
                      backgroundColor: accentColor.withValues(alpha: 0.3),
                    ),
                  ),
                )
              else if (matchedFields.contains(DuaMatchField.transliteration) &&
                  transliteration.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: DuaHighlightText(
                    text: transliteration,
                    searchQuery: searchQuery,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: bodySmallStyle.copyWith(
                      color: tokens.textSecondary.withValues(alpha: 0.8),
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                    ),
                    highlightStyle: bodySmallStyle.copyWith(
                      color: tokens.textSecondary.withValues(alpha: 0.8),
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                      backgroundColor: accentColor.withValues(alpha: 0.3),
                    ),
                  ),
                )
              else if (matchedFields.contains(DuaMatchField.note) &&
                  note.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: DuaHighlightText(
                    text: note,
                    searchQuery: searchQuery,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: bodySmallStyle.copyWith(
                      color: tokens.textSecondary.withValues(alpha: 0.8),
                      fontSize: 11,
                    ),
                    highlightStyle: bodySmallStyle.copyWith(
                      color: tokens.textSecondary.withValues(alpha: 0.8),
                      fontSize: 11,
                      backgroundColor: accentColor.withValues(alpha: 0.3),
                    ),
                  ),
                )
              else if (matchedFields.contains(DuaMatchField.category) &&
                  effectiveCategoryName.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: DuaHighlightText(
                    text: effectiveCategoryName,
                    searchQuery: searchQuery,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: bodySmallStyle.copyWith(
                      color: tokens.textSecondary.withValues(alpha: 0.8),
                      fontSize: 11,
                    ),
                    highlightStyle: bodySmallStyle.copyWith(
                      color: tokens.textSecondary.withValues(alpha: 0.8),
                      fontSize: 11,
                      backgroundColor: accentColor.withValues(alpha: 0.3),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
      trailing: Icon(
        Icons.arrow_forward_ios_rounded,
        size: 11,
        color: tokens.textSecondary.withValues(alpha: 0.4),
      ),
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
    );
  }
}

/// Maps specific seeded Duas to recommended repetition counts.
int _getRecommendedCount(String duaId) {
  if (duaId == 'dua_la_ilaha_illa_anta') return 7;
  if (duaId == 'dua_rabbi_zidni_ilma') return 3;
  if (duaId == 'dua_rabbana_atina') return 3;
  if (duaId == 'dua_rabbana_zalamna') return 3;
  return 1; // Default count is 1
}
