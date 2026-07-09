import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/database/app_database.dart';
import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';
import '../../utils/daily_amal_l10n_helper.dart';
import '../../models/daily_amal_preset_item.dart';
import '../../models/daily_amal_preset_pack.dart';

Future<void> showDailyAmalPresetSelectionSheet({
  required BuildContext context,
  required DailyAmalPresetPack pack,
  required List<TrackerCategory> categories,
  required List<TrackerItem> existingItems,
  required Future<void> Function(List<DailyAmalPresetItem>) onApply,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (context) => _SelectionSheet(
      pack: pack,
      categories: categories,
      existingItems: existingItems,
      onApply: onApply,
    ),
  );
}

class _SelectionSheet extends StatefulWidget {
  const _SelectionSheet({
    required this.pack,
    required this.categories,
    required this.existingItems,
    required this.onApply,
  });

  final DailyAmalPresetPack pack;
  final List<TrackerCategory> categories;
  final List<TrackerItem> existingItems;
  final Future<void> Function(List<DailyAmalPresetItem>) onApply;

  @override
  State<_SelectionSheet> createState() => _SelectionSheetState();
}

class _SelectionSheetState extends State<_SelectionSheet> {
  late final Set<String> _existingTitleKeys;
  final Set<DailyAmalPresetItem> _selectedItems = {};
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _existingTitleKeys = {
      for (final item in widget.existingItems)
        DailyAmalL10nHelper.canonicalItemTitleKey(item.title),
    };

    for (final item in widget.pack.items) {
      if (!_existingTitleKeys.contains(item.key)) {
        _selectedItems.add(item);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.lg,
        bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.pack.title,
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.selectItemsToAdd,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  for (final item in widget.pack.items) ...[
                    _buildItemTile(item, tokens, textTheme, colorScheme),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _isSaving
                      ? null
                      : () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(tokens.pillRadius),
                    ),
                  ),
                  child: Text(l10n.cancel),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: FilledButton(
                  onPressed: (_isSaving || _selectedItems.isEmpty)
                      ? null
                      : () async {
                          final navigator = Navigator.of(context);
                          setState(() => _isSaving = true);
                          try {
                            await widget.onApply(_selectedItems.toList());
                            if (!mounted) return;
                            navigator.pop();
                            navigator.pop();
                          } catch (error) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(error.toString())),
                            );
                          } finally {
                            if (mounted) {
                              setState(() => _isSaving = false);
                            }
                          }
                        },
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(tokens.pillRadius),
                    ),
                    backgroundColor: tokens.primaryAccent,
                    foregroundColor: colorScheme.onPrimary,
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(l10n.save),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildItemTile(
    DailyAmalPresetItem item,
    AppThemeTokens tokens,
    TextTheme textTheme,
    ColorScheme colorScheme,
  ) {
    final l10n = AppLocalizations.of(context);
    final exists = _existingTitleKeys.contains(item.key);
    final isSelected = _selectedItems.contains(item);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: exists
            ? null
            : () {
                setState(() {
                  if (isSelected) {
                    _selectedItems.remove(item);
                  } else {
                    _selectedItems.add(item);
                  }
                });
              },
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: exists
                ? tokens.cardBackground.withValues(alpha: 0.5)
                : isSelected
                ? tokens.primaryAccent.withValues(alpha: 0.08)
                : tokens.cardBackground,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(
              color: isSelected && !exists
                  ? tokens.primaryAccent
                  : tokens.borderColor,
              width: isSelected && !exists ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              PremiumRoundIconBadge(
                icon: _getIconData(item.iconKey),
                accent: exists
                    ? tokens.textMuted
                    : isSelected
                    ? tokens.primaryAccent
                    : tokens.textSecondary,
                size: 40,
                iconSize: 20,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: textTheme.titleSmall?.copyWith(
                        color: exists
                            ? tokens.textMuted
                            : colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      exists ? l10n.alreadyAdded : item.categoryName,
                      style: textTheme.bodySmall?.copyWith(
                        color: exists
                            ? tokens.textMuted
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (exists)
                Icon(Icons.check_circle, color: tokens.textMuted, size: 24)
              else if (isSelected)
                Icon(Icons.check_circle, color: tokens.primaryAccent, size: 24)
              else
                Icon(
                  Icons.radio_button_unchecked,
                  color: tokens.borderColor,
                  size: 24,
                ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getIconData(String iconKey) {
    switch (iconKey) {
      case 'menu_book':
        return Icons.menu_book_rounded;
      case 'checklist':
        return Icons.checklist_rounded;
      case 'repeat':
        return Icons.repeat_rounded;
      case 'favorite':
        return Icons.favorite_rounded;
      default:
        return Icons.star_rounded;
    }
  }
}
