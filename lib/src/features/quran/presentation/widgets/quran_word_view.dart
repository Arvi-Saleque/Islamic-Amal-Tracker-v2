import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../../settings/data/text_reading_settings_repository.dart';
import '../../data/quran_reader_store.dart';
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
    this.onTap,
    this.selected = false,
    this.showMeaning = true,
    super.key,
  });

  /// False while a "শব্দে চাপলে" word is not yet tapped.
  final bool showMeaning;

  final QuranAyahWord word;
  final QuranTextLook look;
  final double meaningSize;
  final VoidCallback? onTap;

  /// The word whose meaning is open: a soft tint of the theme behind it.
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final cell = ConstrainedBox(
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
            if (word.meaning case final meaning? when showMeaning)
              Text(
                meaning,
                textAlign: TextAlign.center,
                locale: const Locale('bn'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.textSecondary,
                  fontSize: meaningSize,
                  fontWeight: FontWeight.w400,
                  height: 1.4,
                ),
              ),
          ],
        ),
      ),
    );
    final shown = AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      decoration: BoxDecoration(
        color: selected
            ? tokens.quranAccent.withValues(alpha: 0.14)
            : tokens.quranAccent.withValues(alpha: 0),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: cell,
    );
    if (onTap == null) return shown;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: shown,
    );
  }
}

/// An ayah as words with their meanings, right to left, wrapping, its
/// number at the end. Each Arabic word and its meaning stay together, with
/// room between the words; the tapped word keeps a soft tint while its
/// meaning is open.
class QuranWordByWordText extends ConsumerStatefulWidget {
  const QuranWordByWordText({
    required this.words,
    required this.number,
    required this.look,
    this.showNumber = true,
    this.onWordTap,
    this.meaningsOnTap = false,
    this.meaningSize,
    this.spacing = QuranSpacing.medium,
    super.key,
  });

  /// Meanings stay hidden until their word is tapped; a tap shows that
  /// word's meaning in place (and a second tap hides it) instead of
  /// calling [onWordTap].
  final bool meaningsOnTap;

  /// The meanings' size; null = 80 % of the app's Bangla size.
  final double? meaningSize;

  /// The room between words.
  final QuranSpacing spacing;

  final List<QuranAyahWord> words;
  final int number;
  final QuranTextLook look;
  final bool showNumber;

  /// A word was tapped; the tint stays until the returned future ends.
  final FutureOr<void> Function(int word)? onWordTap;

  @override
  ConsumerState<QuranWordByWordText> createState() =>
      _QuranWordByWordTextState();
}

class _QuranWordByWordTextState extends ConsumerState<QuranWordByWordText> {
  int? _selected;

  /// "শব্দে চাপলে": the words whose meaning is shown.
  final _shown = <int>{};

  void _toggle(int i) =>
      setState(() => _shown.contains(i) ? _shown.remove(i) : _shown.add(i));

  Future<void> _tap(int i) async {
    setState(() => _selected = i);
    try {
      await widget.onWordTap!(i);
    } finally {
      if (mounted && _selected == i) setState(() => _selected = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reading =
        ref.watch(arabicFontSettingsProvider).value ??
        ArabicFontSettings.defaults;
    final meaningSize =
        widget.meaningSize ??
        (reading.effective.banglaSize * 0.8).clamp(12.0, 22.0);
    final words = widget.words;
    final onTap = widget.meaningsOnTap;
    final gap = switch (widget.spacing) {
      QuranSpacing.compact => AppSpacing.xs,
      QuranSpacing.medium => AppSpacing.sm,
      QuranSpacing.relaxed => AppSpacing.lg,
    };
    return Wrap(
      textDirection: TextDirection.rtl,
      crossAxisAlignment: WrapCrossAlignment.start,
      spacing: gap,
      runSpacing: gap,
      children: [
        for (var i = 0; i < words.length; i++)
          QuranWordCell(
            word: words[i],
            look: widget.look,
            meaningSize: meaningSize,
            showMeaning: !onTap || _shown.contains(i),
            selected: onTap ? _shown.contains(i) : _selected == i,
            onTap: onTap
                ? () => _toggle(i)
                : widget.onWordTap == null
                ? null
                : () => _tap(i),
          ),
        if (widget.showNumber)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: AyahNumberBadge(
              number: widget.number,
              size: widget.look.fontSize,
            ),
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

/// One tapped word: the Arabic large, its Bangla meaning, the source.
Future<void> showQuranWordSheet({
  required BuildContext context,
  required String body,
  required int index,
  required int word,
  required QuranTextLook look,
  required String title,
}) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (sheetContext) => Consumer(
      builder: (sheetContext, ref, _) {
        final tokens = sheetContext.tokens;
        final theme = Theme.of(sheetContext);
        final l10n = AppLocalizations.of(sheetContext);
        final meanings = ref.watch(quranWordMeaningsProvider);
        final words = quranAyahWords(body, meanings.value?.at(index));
        final picked = word < words.length ? words[word] : null;
        final big = QuranTextLook(
          font: look.font,
          fontSize: 40,
          lineHeight: 1.9,
        );
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: tokens.quranInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (picked != null)
                Text(
                  big.display(picked.arabic),
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  locale: const Locale('ar'),
                  style: big.style(tokens.textPrimary),
                ),
              const SizedBox(height: AppSpacing.sm),
              if (meanings.isLoading)
                const Center(child: CircularProgressIndicator())
              else
                Text(
                  picked?.meaning ?? '—',
                  textAlign: TextAlign.center,
                  locale: const Locale('bn'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.quranWordMeaningsSource,
                textAlign: TextAlign.center,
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
