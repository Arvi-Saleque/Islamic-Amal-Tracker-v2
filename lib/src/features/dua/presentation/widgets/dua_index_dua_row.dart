import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../utils/dua_l10n_helper.dart';
import 'dua_highlight_text.dart';

/// A tappable row widget representing a single supplication (DuaEntry) in a book index.
/// Shows the entry title, repeat count, source reference, and mini status icons.
class DuaIndexDuaRow extends StatelessWidget {
  const DuaIndexDuaRow({
    required this.entry,
    required this.index,
    required this.isFavorite,
    required this.hasReminder,
    required this.accentColor,
    required this.onTap,
    this.searchQuery = '',
    super.key,
  });

  final DuaEntry entry;
  final int index;
  final bool isFavorite;
  final bool hasReminder;
  final Color accentColor;
  final VoidCallback onTap;
  final String searchQuery;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    // Format repeat count text
    final recommendedCount = _getRecommendedCount(entry.id);
    final countText = DuaL10nHelper.repeatCount(context, recommendedCount);
    final title = DuaL10nHelper.entryTitle(context, entry);
    final sourceReference = DuaL10nHelper.entrySourceReference(context, entry);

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
            AppTimeFormatter.localizeDigits('${index + 1}', DuaL10nHelper.isBangla(context) ? 'bn' : 'en'),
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
              searchQuery: searchQuery,
              style: textTheme.bodyLarge!.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 14.5,
              ),
              highlightStyle: textTheme.bodyLarge!.copyWith(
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
        child: Row(
          children: [
            if (sourceReference.isNotEmpty)
              Expanded(
                child: Text(
                  sourceReference,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ),
            const SizedBox(width: 8),
            // Status Icons (Heart & Bell)
            if (isFavorite)
              Icon(Icons.favorite_rounded, color: tokens.dangerColor, size: 13),
            if (isFavorite && hasReminder) const SizedBox(width: 4),
            if (hasReminder)
              Icon(
                Icons.notifications_active_rounded,
                color: tokens.warning,
                size: 13,
              ),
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
