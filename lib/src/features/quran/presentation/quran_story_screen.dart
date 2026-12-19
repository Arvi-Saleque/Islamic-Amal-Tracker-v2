import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/feedback/premium_error_card.dart';
import '../../../shared/widgets/reader/sequence_reader.dart';
import '../../settings/data/text_reading_settings_repository.dart';
import '../data/quran_reader_store.dart';
import '../data/quran_repository.dart';
import '../domain/quran_display.dart';
import '../domain/quran_models.dart';
import 'quran_l10n.dart';
import 'widgets/quran_ayah_view.dart';
import 'widgets/quran_sheets.dart';
import 'widgets/quran_keep_awake.dart';

/// Story mode (the owner, 2026-12-18): one ayah a screen in a big font;
/// swipe up or tap for the next one, like reels. Reads [range] from
/// [start]; reading here does not move "continue reading" and is not put
/// in the reading log (the owner, 2026-12-18).
Future<void> openQuranStory(
  BuildContext context,
  QuranRange range, {
  QuranRef? start,
}) {
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (_) => QuranStoryScreen(range: range, start: start),
    ),
  );
}

/// The whole of [surah] as a range.
QuranRange quranSurahRange(QuranData data, int surah) => QuranRange(
  QuranRef(surah, 1),
  QuranRef(surah, data.surah(surah).ayahCount),
);

/// The story page's size: bigger than the reader's, within limits.
double quranStoryFontSize(double readerSize) =>
    (readerSize * 1.3).clamp(34.0, 72.0).toDouble();

class QuranStoryScreen extends ConsumerWidget {
  const QuranStoryScreen({required this.range, this.start, super.key});

  final QuranRange range;
  final QuranRef? start;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      QuranKeepAwake(child: _buildStory(context, ref));

  Widget _buildStory(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final data = ref.watch(quranDataProvider).value;
    if (data == null) {
      return Scaffold(
        backgroundColor: tokens.pageBackground,
        appBar: AppBar(backgroundColor: tokens.pageBackground),
        body: ref.watch(quranDataProvider).hasError
            ? Padding(
                padding: EdgeInsets.all(tokens.pagePadding),
                child: PremiumErrorCard(message: l10n.quranLoadError),
              )
            : const Center(child: CircularProgressIndicator()),
      );
    }

    final first = data.indexOf(range.start);
    final last = data.indexOf(range.end);
    final count = last - first + 1;
    var initial = 0;
    final from = start;
    if (from != null && data.isValid(from)) {
      initial = (data.indexOf(from) - first).clamp(0, count - 1);
    }

    final app =
        ref.watch(arabicFontSettingsProvider).value ??
        ArabicFontSettings.defaults;
    final prefs =
        ref.watch(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
    final readerSize = prefs.fontSizeOr(app);
    final look = QuranTextLook(
      font: prefs.effectiveFont,
      fontSize: quranStoryFontSize(readerSize),
      lineHeight: 2.1,
    );
    final headerLook = QuranTextLook(
      font: prefs.effectiveFont,
      fontSize: readerSize,
      lineHeight: 2.0,
    );
    final nextSurah =
        range.end.surah < QuranData.surahCount &&
            range.end.ayah == data.surah(range.end.surah).ayahCount
        ? range.end.surah + 1
        : null;

    return SequenceReader(
      itemCount: count,
      initialIndex: initial,
      tapToAdvance: true,
      title: range.isOneSurah
          ? l10n.quranSurahName(context.surahName(range.start.surah))
          : context.rangeLabel(range),
      subtitleBuilder: (i) => l10n.quranJuzPage(
        context.qn(data.juzAt(first + i)),
        context.qn(data.pageAt(first + i)),
      ),
      positionLabel: (i) => '${context.qn(i + 1)}/${context.qn(count)}',
      actions: [
        IconButton(
          tooltip: l10n.quranReaderSettings,
          icon: const Icon(Icons.text_fields_rounded),
          onPressed: () => showQuranReaderSettings(context),
        ),
      ],
      pageBuilder: (context, i) => _StoryAyahPage(
        data: data,
        index: first + i,
        look: look,
        headerLook: headerLook,
      ),
      bottomBuilder: (context, nav) => SequenceReaderBar(
        nav: nav,
        axis: Axis.vertical,
        previousTooltip: l10n.quranStoryPrevious,
        nextTooltip: l10n.quranStoryNext,
        hint: nav.isFirst && !nav.onFinish ? l10n.quranStoryHint : null,
      ),
      finishBuilder: (context, nav) => _StoryFinish(
        nextSurah: nextSurah,
        onAgain: () => nav.goTo(0),
        onNextSurah: nextSurah == null
            ? null
            : () => Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      QuranStoryScreen(range: quranSurahRange(data, nextSurah)),
                ),
              ),
      ),
    );
  }
}

/// One ayah, centred; the surah's heading above its first ayah. A long
/// ayah scrolls, and pulling on past its end moves on.
class _StoryAyahPage extends StatelessWidget {
  const _StoryAyahPage({
    required this.data,
    required this.index,
    required this.look,
    required this.headerLook,
  });

  final QuranData data;
  final int index;
  final QuranTextLook look;
  final QuranTextLook headerLook;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final ayahRef = data.refAt(index);
    final parts = ayahDisplayParts(data, index);

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: tokens.pagePadding,
          vertical: AppSpacing.lg,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: constraints.maxHeight - AppSpacing.lg * 2,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (ayahRef.ayah == 1)
                QuranSurahHeader(
                  surah: data.surah(ayahRef.surah),
                  look: headerLook,
                  bismillah: parts.bismillah,
                ),
              const SizedBox(height: AppSpacing.md),
              Semantics(
                label: context.surahAyahLabel(ayahRef),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: look.display(parts.body)),
                      const TextSpan(text: ' '),
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: AyahNumberBadge(
                          number: ayahRef.ayah,
                          size: look.fontSize * 0.7,
                        ),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  locale: const Locale('ar'),
                  style: look.style(tokens.textPrimary),
                ),
              ),
              if (data.isSajdaAt(index)) ...[
                const SizedBox(height: AppSpacing.md),
                Center(
                  child: Chip(
                    avatar: Icon(
                      Icons.south_rounded,
                      size: 16,
                      color: tokens.dua,
                    ),
                    label: Text(l10n.quranSajdaHint),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StoryFinish extends StatelessWidget {
  const _StoryFinish({
    required this.nextSurah,
    required this.onAgain,
    required this.onNextSurah,
  });

  final int? nextSurah;
  final VoidCallback onAgain;
  final VoidCallback? onNextSurah;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_rounded, size: 64, color: tokens.success),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.quranRangeDone,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (onNextSurah != null) ...[
              FilledButton(
                onPressed: onNextSurah,
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.primaryAccent,
                  minimumSize: const Size(240, 48),
                ),
                child: Text(
                  l10n.quranStoryNextSurah(
                    l10n.quranSurahName(context.surahName(nextSurah!)),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            OutlinedButton(
              onPressed: onAgain,
              style: OutlinedButton.styleFrom(minimumSize: const Size(240, 48)),
              child: Text(l10n.quranStoryAgain),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: Text(l10n.quranStoryClose),
            ),
          ],
        ),
      ),
    );
  }
}
