import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../../settings/data/text_reading_settings_repository.dart';
import '../../data/quran_word_meanings_repository.dart';
import '../../domain/quran_word_meanings.dart';
import 'quran_ayah_view.dart';
import 'quran_look.dart';

/// One word: the Arabic, and its Bangla meaning under it.
class QuranWordCell extends StatelessWidget {
  const QuranWordCell({
    required this.word,
    required this.look,
    required this.meaningSize,
    super.key,
  });

  final QuranAyahWord word;
  final QuranTextLook look;
  final double meaningSize;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: look.fontSize * 6),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xs,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              look.display(word.arabic),
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              locale: const Locale('ar'),
              style: look.style(tokens.textPrimary).copyWith(height: 1.7),
            ),
            if (word.meaning case final meaning?)
              Text(
                meaning,
                textAlign: TextAlign.center,
                locale: const Locale('bn'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.quranInk,
                  fontSize: meaningSize,
                  height: 1.35,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// An ayah as words with their meanings, right to left, wrapping, its
/// number at the end.
class QuranWordByWordText extends ConsumerWidget {
  const QuranWordByWordText({
    required this.words,
    required this.number,
    required this.look,
    super.key,
  });

  final List<QuranAyahWord> words;
  final int number;
  final QuranTextLook look;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reading =
        ref.watch(arabicFontSettingsProvider).value ??
        ArabicFontSettings.defaults;
    final meaningSize = (reading.effective.banglaSize * 0.8).clamp(12.0, 22.0);
    return Wrap(
      textDirection: TextDirection.rtl,
      crossAxisAlignment: WrapCrossAlignment.start,
      runSpacing: AppSpacing.sm,
      children: [
        for (final word in words)
          QuranWordCell(word: word, look: look, meaningSize: meaningSize),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xs),
          child: AyahNumberBadge(number: number, size: look.fontSize),
        ),
      ],
    );
  }
}

/// The word-by-word meanings of one ayah, in a sheet.
Future<void> showQuranWordMeanings({
  required BuildContext context,
  required String body,
  required int index,
  required String title,
  required QuranTextLook look,
}) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (sheetContext) => Consumer(
      builder: (sheetContext, ref, _) {
        final tokens = sheetContext.tokens;
        final theme = Theme.of(sheetContext);
        final l10n = AppLocalizations.of(sheetContext);
        final meanings = ref.watch(quranWordMeaningsProvider);
        final sheetLook = QuranTextLook(
          font: look.font,
          fontSize: look.fontSize.clamp(24.0, 34.0),
          lineHeight: look.lineHeight,
        );
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          minChildSize: 0.3,
          maxChildSize: 0.95,
          builder: (sheetContext, controller) => ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            children: [
              Text(
                l10n.quranWordMeanings,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                title,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: tokens.quranInk,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              meanings.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(AppSpacing.xl),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, _) => Text(
                  l10n.quranLoadError,
                  style: TextStyle(color: tokens.textSecondary),
                ),
                data: (all) => Wrap(
                  textDirection: TextDirection.rtl,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final word in quranAyahWords(body, all.at(index)))
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: tokens.quranSoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: QuranWordCell(
                          word: word,
                          look: sheetLook,
                          meaningSize: 15,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.quranWordMeaningsSource,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}
