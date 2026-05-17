import 'package:flutter/material.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../dua_category_filters.dart';
import 'dua_detail_actions.dart';

class DuaDetailHeader extends StatelessWidget {
  const DuaDetailHeader({
    required this.entry,
    required this.category,
    required this.isFavorite,
    required this.reminderEnabled,
    required this.onAddToAmal,
    required this.onReminder,
    required this.onFavorite,
    super.key,
  });

  final DuaEntry entry;
  final DuaCategory? category;
  final bool isFavorite;
  final bool reminderEnabled;
  final VoidCallback onAddToAmal;
  final VoidCallback onReminder;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return Row(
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
                style: textTheme.titleLarge?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                category?.name ?? l10n.dua,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        DuaDetailActions(
          isFavorite: isFavorite,
          reminderEnabled: reminderEnabled,
          onAddToAmal: onAddToAmal,
          onReminder: onReminder,
          onFavorite: onFavorite,
        ),
      ],
    );
  }
}
