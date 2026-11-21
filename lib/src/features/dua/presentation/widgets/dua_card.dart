import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';

import '../../data/dua_repository.dart';
import '../sheets/dua_detail_sheet.dart';
import '../../utils/dua_l10n_helper.dart';
import '../../utils/dua_icon_helper.dart';
import '../../utils/dua_search_helper.dart';
import '../../models/dua_search_models.dart';
import '../widgets/dua_highlight_text.dart';
import '../widgets/quran_arabic_text.dart';
import '../../../settings/data/text_reading_settings_repository.dart';
import '../../../routine_times/data/routine_amal_set.dart';
import '../../../routine_times/routine_times_providers.dart';

/// A premium, highly customizable, and reusable Dua Card.
/// Can be easily instantiated from direct code or backend payloads.
class DuaCard extends ConsumerWidget {
  const DuaCard({
    required this.entry,
    this.category,
    this.state,
    this.reminder,
    this.searchQuery = '',
    this.searchMatch,
    this.onTap,
    this.onFavoriteTap,
    this.onReminderTap,
    this.onAddToRoutineTap,
    super.key,
  });

  final DuaEntry entry;
  final DuaCategory? category;
  final DuaUserState? state;
  final ReminderRule? reminder;

  /// The search query to highlight inside the card (supports phonetic alias terms)
  final String searchQuery;

  /// Contains information about which fields matched the query
  final DuaSearchMatch? searchMatch;

  /// Custom callbacks to override standard actions (useful for backend or custom lists)
  final VoidCallback? onTap;
  final VoidCallback? onFavoriteTap;
  final VoidCallback? onReminderTap;
  final VoidCallback? onAddToRoutineTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    final isFavorite = state?.isFavorite ?? false;

    final title =
        searchMatch?.matchedTexts[DuaMatchField.title] ??
        DuaL10nHelper.entryTitle(context, entry);
    final meaning =
        searchMatch?.matchedTexts[DuaMatchField.meaning] ??
        DuaL10nHelper.entryMeaning(context, entry);
    final sourceReference = DuaL10nHelper.withAyahPartLabel(
      context,
      entry,
      searchMatch?.matchedTexts[DuaMatchField.reference] ??
          DuaL10nHelper.entrySourceReference(context, entry),
    );
    final transliteration = DuaL10nHelper.isQuranicText(entry)
        ? ''
        : (searchMatch?.matchedTexts[DuaMatchField.transliteration] ??
              DuaL10nHelper.entryTransliteration(context, entry));
    final note =
        searchMatch?.matchedTexts[DuaMatchField.note] ??
        DuaL10nHelper.entryNote(context, entry);
    final categoryName = category != null
        ? DuaL10nHelper.localizeCategoryName(context, category!)
        : '';
    final effectiveCategoryName =
        searchMatch?.matchedTexts[DuaMatchField.category] ?? categoryName;
    final matchedArabic = searchMatch?.matchedTexts[DuaMatchField.arabic];
    final fontSettings = ref.watch(arabicFontSettingsProvider).value;
    // "রুটিনে আছে: এশার পর": seen before opening the dua (2026-11-21).
    final routineKeys =
        ref.watch(duaRoutineTimesProvider).value?[entry.id] ?? const [];
    final timeLabels = routineKeys.isEmpty
        ? const <Object, String>{}
        : {
            for (final option in routineTimeOptions(
              l10n,
              ref.watch(routineTimesForPickersProvider),
            ))
              option.key: option.label,
          };
    final routineLabels = [for (final key in routineKeys) ?timeLabels[key]];

    final configuredArabic = fontSettings != null
        ? DuaL10nHelper.entryArabicText(
            entry,
            scriptMode: fontSettings.scriptMode,
          )
        : entry.arabicText;

    final searchTerms = DuaSearchHelper.getSearchTermsForQuery(searchQuery);
    final configuredArabicMatches =
        searchQuery.isNotEmpty &&
        DuaSearchHelper.checkMatches(
              configuredArabic,
              searchTerms,
              isArabic: true,
            ) !=
            null;
    final showArabicFallbackSnippet =
        matchedArabic != null &&
        !configuredArabicMatches &&
        matchedArabic != configuredArabic;

    // Handle default fallbacks if custom callbacks are not provided
    final handleTap =
        onTap ??
        () => showDuaDetailSheet(
          context,
          entry,
          category,
          state,
          reminder,
          searchQuery: searchQuery,
        );

    final handleFavoriteTap =
        onFavoriteTap ??
        () {
          ref
              .read(duaRepositoryProvider)
              .setFavorite(duaId: entry.id, isFavorite: !isFavorite);
        };

    final handleReminderTap =
        onReminderTap ?? () => showDuaReminderSheet(context, entry, reminder);

    final handleAddToRoutineTap =
        onAddToRoutineTap ?? () => addDuaToRoutine(context, ref, entry);

    return PremiumCard(
      accent: tokens.dua,
      onTap: handleTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: Small icon/badge, Title, Favorite icon
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              PremiumRoundBadge(
                icon: duaIconForKey(category?.iconKey ?? 'menu_book'),
                color: tokens.dua,
                size: AppIconSizes.md,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: DuaHighlightText(
                  text: title,
                  searchQuery:
                      searchMatch == null ||
                          searchMatch!.matchedFields.contains(
                            DuaMatchField.title,
                          )
                      ? searchQuery
                      : '',
                  style: textTheme.titleMedium!.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                tooltip: isFavorite ? l10n.removeFavorite : l10n.favorite,
                onPressed: handleFavoriteTap,
                icon: Icon(
                  isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: tokens.dua,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.xs),

          // Second row: Source/category badge, optional reminder indicator
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: tokens.dua.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppSpacing.sm),
                ),
                child: category != null
                    ? DuaHighlightText(
                        text: effectiveCategoryName,
                        searchQuery:
                            searchMatch == null ||
                                searchMatch!.matchedFields.contains(
                                  DuaMatchField.category,
                                )
                            ? searchQuery
                            : '',
                        style: textTheme.bodySmall!.copyWith(
                          color: tokens.dua,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    : Text(
                        l10n.dua,
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.dua,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
              Text('•', style: TextStyle(color: colorScheme.onSurfaceVariant)),
              DuaHighlightText(
                text: sourceReference,
                searchQuery:
                    searchMatch == null ||
                        searchMatch!.matchedFields.contains(
                          DuaMatchField.reference,
                        )
                    ? searchQuery
                    : '',
                style: textTheme.bodySmall!.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (reminder?.isEnabled ?? false) ...[
                const SizedBox(width: AppSpacing.xs),
                Icon(
                  Icons.notifications_active_rounded,
                  size: AppIconSizes.xs,
                  color: tokens.dua,
                ),
              ],
              if (routineLabels.isNotEmpty)
                Container(
                  key: const ValueKey('dua-card-in-routine'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.cardBackgroundSoft,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(
                      color: tokens.dua.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.event_repeat_rounded,
                        size: AppIconSizes.xs,
                        color: tokens.dua,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          l10n.duaInRoutine(routineLabels.join(', ')),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),

          const SizedBox(height: AppSpacing.md),

          Align(
            alignment: Alignment.centerRight,
            child: (fontSettings != null)
                ? QuranArabicText(
                    text: configuredArabic,
                    fontSize: 26.0,
                    bold: fontSettings.effective.bold,
                    fontMode: DuaL10nHelper.entryArabicFontMode(
                      entry,
                      fontSettings,
                    ),
                    searchQuery: configuredArabicMatches ? searchQuery : null,
                  )
                : (configuredArabicMatches
                      ? DuaHighlightText(
                          text: configuredArabic,
                          searchQuery: searchQuery,
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.right,
                          style: textTheme.titleLarge!.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w700,
                            height: 1.7,
                            fontSize: 24,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        )
                      : Text(
                          configuredArabic,
                          textAlign: TextAlign.right,
                          textDirection: TextDirection.rtl,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleLarge?.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w700,
                            height: 1.7,
                          ),
                        )),
          ),
          if (showArabicFallbackSnippet)
            Padding(
              padding: const EdgeInsets.only(
                top: AppSpacing.sm,
                bottom: AppSpacing.xs,
              ),
              child: QuranArabicText(
                text: matchedArabic,
                fontSize: 18,
                fontMode:
                    matchedArabic ==
                        DuaL10nHelper.metadataOf(entry)['arabic_indopak']
                    ? ArabicFontMode.noorehuda
                    : (fontSettings ?? ArabicFontSettings.defaults).fontMode,
                searchQuery: searchQuery,
                color: tokens.textSecondary,
                textAlign: TextAlign.right,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),

          const SizedBox(height: AppSpacing.sm),
          DuaHighlightText(
            text: meaning,
            searchQuery:
                searchMatch == null ||
                    searchMatch!.matchedFields.contains(DuaMatchField.meaning)
                ? searchQuery
                : '',
            style: textTheme.bodyMedium!.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: AppLineHeights.normal,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),

          if (searchMatch != null) ...[
            if (searchMatch!.matchedFields.contains(
                  DuaMatchField.transliteration,
                ) &&
                transliteration.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: DuaHighlightText(
                  text: transliteration,
                  searchQuery: searchQuery,
                  style: textTheme.bodyMedium!.copyWith(
                    color: tokens.textSecondary,
                    height: AppLineHeights.relaxed,
                    fontStyle: FontStyle.italic,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            if (searchMatch!.matchedFields.contains(DuaMatchField.note))
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: DuaHighlightText(
                  text: note,
                  searchQuery: searchQuery,
                  style: textTheme.bodyMedium!.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: AppLineHeights.relaxed,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],

          const SizedBox(height: AppSpacing.md),

          // Bottom action row: Read, Reminder, Add to Amal
          Row(
            children: [
              FilledButton.tonalIcon(
                onPressed: handleTap,
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.dua.withValues(alpha: 0.1),
                  foregroundColor: tokens.dua,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(
                  Icons.menu_book_rounded,
                  size: AppIconSizes.sm,
                ),
                label: Text(
                  DuaL10nHelper.read(context),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: l10n.reminder,
                onPressed: handleReminderTap,
                icon: Icon(
                  reminder?.isEnabled ?? false
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_none_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
                visualDensity: VisualDensity.compact,
              ),
              IconButton(
                tooltip: l10n.assignToRoutine,
                onPressed: handleAddToRoutineTap,
                icon: Icon(
                  Icons.playlist_add_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
