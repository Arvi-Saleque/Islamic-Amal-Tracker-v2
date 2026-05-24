import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../models/reading_header_action.dart';
import '../providers/selected_reading_date_controller.dart';
import '../sheets/presets/reading_preset_sheet.dart';

class ReadingSanctuaryHeader extends ConsumerWidget {
  const ReadingSanctuaryHeader({required this.onAddPressed, super.key});

  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = tokens.readingAccent;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // 1. Light cream/gold gradient background
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tokens.cardBackground,
                      Color.lerp(tokens.cardBackground, accent, 0.06)!,
                    ],
                  ),
                ),
              ),
            ),

            // 2. Subtle Islamic geometric background pattern overlay
            Positioned(
              top: 0,
              bottom: 0,
              right: 0,
              width: 180,
              child: Opacity(
                opacity: isDark ? 0.08 : 0.15,
                child: ShaderMask(
                  shaderCallback: (rect) {
                    return LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        Colors.transparent,
                        accent.withValues(alpha: 0.1),
                        accent,
                      ],
                      stops: const [0.0, 0.4, 1.0],
                    ).createShader(rect);
                  },
                  blendMode: BlendMode.dstIn,
                  child: Image.asset(
                    'assets/images/home/cover.webp',
                    fit: BoxFit.cover,
                    alignment: Alignment.centerRight,
                  ),
                ),
              ),
            ),

            // 3. Main Row Content
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.lg + 2,
              ),
              child: Row(
                children: [
                  // Icon on the left
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.menu_book_rounded,
                      color: accent,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md + 2),

                  // Text content in the center
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.reading,
                          style: textTheme.headlineMedium?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w900,
                            fontSize: 26,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          l10n.readingHeaderSubtitle,
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Tune/Menu button on the right
                  GestureDetector(
                    onTap: () => _showHeaderMenu(context, ref),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: isDark
                            ? tokens.cardBackgroundSoft
                            : tokens.cardBackground,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: tokens.shadowColor.withValues(
                              alpha: isDark ? 0.15 : 0.06,
                            ),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                        border: Border.all(
                          color: accent.withValues(alpha: 0.15),
                          width: 1.0,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(Icons.tune_rounded, color: accent, size: 20),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showHeaderMenu(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final categories =
        ref
            .read(readingCategoriesProvider)
            .whenOrNull(data: (value) => value) ??
        const [];
    final items =
        ref.read(readingItemsProvider).whenOrNull(data: (value) => value) ??
        const [];

    final selection = await showModalBottomSheet<ReadingHeaderAction>(
      context: context,
      showDragHandle: true,
      useRootNavigator: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.add_rounded),
              title: Text(l10n.addNewReading),
              onTap: () =>
                  Navigator.of(context).pop(ReadingHeaderAction.addCustom),
            ),
            ListTile(
              leading: const Icon(Icons.auto_awesome_rounded),
              title: Text(l10n.addFromPresets),
              onTap: () =>
                  Navigator.of(context).pop(ReadingHeaderAction.presets),
            ),
          ],
        ),
      ),
    );

    if (selection == null || !context.mounted) return;

    switch (selection) {
      case ReadingHeaderAction.presets:
        await showReadingPresetSheet(
          context: context,
          categories: categories,
          existingItems: items,
        );
        break;
      case ReadingHeaderAction.addCustom:
        onAddPressed();
        break;
    }
  }
}
