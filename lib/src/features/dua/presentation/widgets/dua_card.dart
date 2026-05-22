import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';

import '../../data/dua_repository.dart';
import '../sheets/dua_detail_sheet.dart';
import '../../utils/dua_l10n_helper.dart';
import 'dua_category_filters.dart';

class DuaCard extends ConsumerWidget {
  const DuaCard({
    required this.entry,
    required this.category,
    required this.state,
    required this.reminder,
    super.key,
  });

  final DuaEntry entry;
  final DuaCategory? category;
  final DuaUserState? state;
  final ReminderRule? reminder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final isFavorite = state?.isFavorite ?? false;

    // Prefer Bangla meaning if available, fallback to English
    final meaning =
        (entry.banglaMeaning != null && entry.banglaMeaning!.isNotEmpty)
        ? entry.banglaMeaning!
        : entry.englishMeaning;

    return PremiumCard(
      accent: tokens.dua,
      onTap: () =>
          showDuaDetailSheet(context, entry, category, state, reminder),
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
                child: Text(
                  entry.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              IconButton(
                tooltip: isFavorite ? l10n.removeFavorite : l10n.favorite,
                onPressed: () => ref
                    .read(duaRepositoryProvider)
                    .setFavorite(duaId: entry.id, isFavorite: !isFavorite),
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
                child: Text(
                  category?.name ?? l10n.dua,
                  style: textTheme.bodySmall?.copyWith(
                    color: tokens.dua,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text('•', style: TextStyle(color: colorScheme.onSurfaceVariant)),
              Text(
                entry.sourceReference,
                style: textTheme.bodySmall?.copyWith(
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
            ],
          ),

          const SizedBox(height: AppSpacing.md),

          // Main preview: Arabic and Meaning
          Text(
            entry.arabicText,
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleLarge?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w700,
              height: AppLineHeights.relaxed,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            meaning,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: AppLineHeights.normal,
            ),
          ),

          const SizedBox(height: AppSpacing.md),

          // Bottom action row: Read, Reminder, Add to Amal
          Row(
            children: [
              FilledButton.tonalIcon(
                onPressed: () => showDuaDetailSheet(
                  context,
                  entry,
                  category,
                  state,
                  reminder,
                ),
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
                onPressed: () => showDuaReminderSheet(context, entry, reminder),
                icon: Icon(
                  reminder?.isEnabled ?? false
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_none_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
                visualDensity: VisualDensity.compact,
              ),
              IconButton(
                tooltip: l10n.addDuaToDailyAmal,
                onPressed: () => addDuaToDailyAmal(context, ref, entry),
                icon: Icon(
                  Icons.playlist_add_check_rounded,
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
