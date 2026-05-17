import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../reminders/presentation/reminder_sheet.dart';
import '../../data/dua_repository.dart';
import '../sheets/dua_detail_sheet.dart';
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

    return PremiumCard(
      accent: tokens.dua,
      onTap: () =>
          showDuaDetailSheet(context, entry, category, state, reminder),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PremiumRoundBadge(
                icon: duaIconForKey(category?.iconKey ?? 'menu_book'),
                color: tokens.dua,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title,
                      style: textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      category?.name ?? l10n.dua,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (reminder?.isEnabled ?? false) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.notifications_active_outlined,
                            size: AppIconSizes.sm,
                            color: tokens.dua,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Flexible(
                            child: Text(
                              reminderSummary(context, reminder),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall?.copyWith(
                                color: tokens.dua,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.addDuaToDailyAmal,
                onPressed: () => addDuaToDailyAmal(context, ref, entry),
                icon: Icon(Icons.playlist_add_check_rounded, color: tokens.dua),
              ),
              IconButton(
                tooltip: l10n.reminder,
                onPressed: () => showDuaReminderSheet(context, entry, reminder),
                icon: Icon(
                  reminder?.isEnabled ?? false
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_none_rounded,
                  color: tokens.dua,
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
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            entry.arabicText,
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
            style: textTheme.headlineSmall?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w700,
              height: AppLineHeights.relaxed,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            entry.englishMeaning,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: AppLineHeights.normal,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              PremiumMetricChip(
                icon: Icons.verified_outlined,
                label: l10n.source,
                value: entry.sourceReference,
                accent: tokens.dua,
              ),
              const Spacer(),
              Icon(
                Icons.chevron_right_rounded,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
