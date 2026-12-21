import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_mark_palette.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../domain/quran_collections.dart';

/// The icon drawn for a collection icon; [filled] for a picked one.
IconData quranCollectionIconData(
  QuranCollectionIcon icon, {
  bool filled = false,
}) => switch (icon) {
  QuranCollectionIcon.folder =>
    filled ? Icons.folder_rounded : Icons.folder_outlined,
  QuranCollectionIcon.heart =>
    filled ? Icons.favorite_rounded : Icons.favorite_border_rounded,
  QuranCollectionIcon.star =>
    filled ? Icons.star_rounded : Icons.star_border_rounded,
  QuranCollectionIcon.quran =>
    filled ? Icons.menu_book_rounded : Icons.menu_book_outlined,
  QuranCollectionIcon.crescent =>
    filled ? Icons.nightlight_round : Icons.nightlight_outlined,
  QuranCollectionIcon.leaf => filled ? Icons.eco_rounded : Icons.eco_outlined,
  QuranCollectionIcon.bookmark =>
    filled ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
};

/// The icon's name, for screen readers.
String quranCollectionIconLabel(
  AppLocalizations l10n,
  QuranCollectionIcon icon,
) => switch (icon) {
  QuranCollectionIcon.folder => l10n.quranIconFolder,
  QuranCollectionIcon.heart => l10n.quranIconHeart,
  QuranCollectionIcon.star => l10n.quranIconStar,
  QuranCollectionIcon.quran => l10n.quranIconQuran,
  QuranCollectionIcon.crescent => l10n.quranIconCrescent,
  QuranCollectionIcon.leaf => l10n.quranIconLeaf,
  QuranCollectionIcon.bookmark => l10n.quranIconBookmark,
};

/// A mark colour's name, for screen readers.
String quranMarkColorLabel(AppLocalizations l10n, AppMarkColor color) =>
    switch (color) {
      AppMarkColor.gold => l10n.quranColorGold,
      AppMarkColor.teal => l10n.quranColorTeal,
      AppMarkColor.blue => l10n.quranColorBlue,
      AppMarkColor.purple => l10n.quranColorPurple,
      AppMarkColor.pink => l10n.quranColorPink,
      AppMarkColor.orange => l10n.quranColorOrange,
    };

/// The name a suggested collection gets, in the app's language.
String quranSuggestedName(AppLocalizations l10n, QuranSuggestedCollection s) =>
    switch (s) {
      QuranSuggestedCollection.favourite => l10n.quranSuggestFavourite,
      QuranSuggestedCollection.memorize => l10n.quranSuggestMemorize,
      QuranSuggestedCollection.duas => l10n.quranSuggestDuas,
      QuranSuggestedCollection.readAgain => l10n.quranSuggestReadAgain,
      QuranSuggestedCollection.inspiration => l10n.quranSuggestInspiration,
    };

/// The rounded tile with a collection's icon on its soft colour.
class QuranCollectionTile extends StatelessWidget {
  const QuranCollectionTile({
    required this.icon,
    required this.color,
    this.size = 48,
    super.key,
  });

  final QuranCollectionIcon icon;
  final AppMarkColor color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tokens.markSoft(color),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(
        quranCollectionIconData(icon),
        size: size * 0.52,
        color: tokens.markInk(color),
      ),
    );
  }
}

/// A small pill with a collection's icon and name (a saved ayah's tag).
class QuranCollectionTag extends StatelessWidget {
  const QuranCollectionTag({
    required this.label,
    this.icon,
    this.color = AppMarkColor.gold,
    super.key,
  });

  final String label;
  final QuranCollectionIcon? icon;
  final AppMarkColor color;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final ink = tokens.markInk(color);
    return Container(
      constraints: const BoxConstraints(minHeight: 32),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: tokens.markSoft(color),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(quranCollectionIconData(icon!), size: 16, color: ink),
            const SizedBox(width: AppSpacing.xs),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
