import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/feedback/premium_error_card.dart';
import '../../../shared/widgets/reader/sequence_reader.dart';
import '../../settings/data/text_reading_settings_repository.dart';
import '../data/quran_reader_store.dart';
import '../data/quran_repository.dart';
import '../data/quran_translation_repository.dart';
import '../domain/quran_display.dart';
import '../domain/quran_models.dart';
import 'quran_l10n.dart';
import 'quran_share_image.dart';
import 'widgets/quran_audio_mini_player.dart';
import 'widgets/quran_bookmark_actions.dart';
import 'widgets/quran_ayah_view.dart';
import 'widgets/quran_look.dart';
import 'widgets/quran_star_badge.dart';
import 'widgets/quran_sheets.dart';
import 'widgets/quran_tafsir_view.dart';
import 'widgets/quran_keep_awake.dart';
import 'widgets/quran_translation_view.dart';
import 'widgets/quran_word_view.dart';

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
      accent: tokens.quranAccent,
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
      bottomBuilder: (context, nav) => _StoryBottom(
        nav: nav,
        positionLabel: nav.onFinish
            ? null
            : l10n.quranAyahOfTotal(
                context.qn(data.refAt(first + nav.index).ayah),
                context.qn(
                  data.surah(data.refAt(first + nav.index).surah).ayahCount,
                ),
              ),
        nextText: nav.onFinish || nav.isLast
            ? null
            : ayahDisplayParts(data, first + nav.index + 1).body,
        look: headerLook,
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

/// One ayah, centred, over a faint star; the surah's heading above its
/// first ayah. Keep, picture and copy sit at the side, like reels. A long
/// ayah scrolls, and pulling on past its end moves on.
class _StoryAyahPage extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final ayahRef = data.refAt(index);
    final parts = ayahDisplayParts(data, index);
    final bookmarks = ref.watch(quranBookmarksProvider).value ?? const [];
    final kept = bookmarks.any((b) => b.ref == ayahRef);
    final translations = ref.watch(quranShownTranslationsProvider);

    Future<void> toggleKeep() => quranBookmarkTap(context, ref, ayahRef);

    Future<void> copy() async {
      await Clipboard.setData(
        ClipboardData(
          text: quranCopyText(context, ayahRef, data.textAt(index)),
        ),
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.quranCopied)));
    }

    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: Center(
                child: FractionallySizedBox(
                  widthFactor: 1.3,
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: CustomPaint(
                      painter: QuranStarPainter(
                        color: tokens.quranInk.withValues(alpha: 0.07),
                        strokeWidth: 2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: EdgeInsetsDirectional.fromSTEB(
              tokens.pagePadding,
              AppSpacing.lg,
              72,
              AppSpacing.lg,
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
                  if (translations.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    QuranAyahTranslations(
                      index: index,
                      translations: translations,
                      textAlign: TextAlign.center,
                    ),
                  ],
                  if (data.isSajdaAt(index)) ...[
                    const SizedBox(height: AppSpacing.md),
                    Center(
                      child: Chip(
                        avatar: Icon(
                          Icons.south_rounded,
                          size: 16,
                          color: tokens.quranInk,
                        ),
                        label: Text(l10n.quranSajdaHint),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        PositionedDirectional(
          end: AppSpacing.sm,
          bottom: AppSpacing.lg,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _StoryAction(
                icon: kept
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                label: kept ? l10n.quranKept : l10n.quranKeep,
                onTap: toggleKeep,
              ),
              _StoryAction(
                icon: Icons.image_outlined,
                label: l10n.quranPicture,
                onTap: () => openQuranAyahImage(context, ayahRef),
              ),
              _StoryAction(
                icon: Icons.translate_rounded,
                label: l10n.quranWordMeanings,
                onTap: () => showQuranWordMeanings(
                  context: context,
                  body: parts.body,
                  index: index,
                  title: context.surahAyahLabel(ayahRef),
                  look: look,
                ),
              ),
              _StoryAction(
                icon: Icons.menu_book_rounded,
                label: l10n.quranTafsir,
                onTap: () => showQuranTafsir(
                  context: context,
                  index: index,
                  title: context.surahAyahLabel(ayahRef),
                ),
              ),
              _StoryAction(
                icon: Icons.copy_rounded,
                label: l10n.quranCopyShort,
                onTap: copy,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A round button with its word under it, at the side of a story page.
class _StoryAction extends StatelessWidget {
  const _StoryAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Semantics(
        button: true,
        label: label,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: ExcludeSemantics(
            child: Column(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: tokens.cardBackground,
                    shape: BoxShape.circle,
                    border: Border.all(color: tokens.borderColor),
                  ),
                  child: Icon(icon, size: 20, color: tokens.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: tokens.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Under a story page: "swipe up" and a peek at the next ayah, which
/// opens it when tapped; arrows for those who don't swipe.
class _StoryBottom extends StatelessWidget {
  const _StoryBottom({
    required this.nav,
    required this.positionLabel,
    required this.nextText,
    required this.look,
  });

  final SequenceReaderNav nav;
  final String? positionLabel;
  final String? nextText;
  final QuranTextLook look;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Recitation playing: the mini player over the story's controls.
          const QuranMiniPlayerSlot(safeBottom: false),
          if (!nav.onFinish)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.keyboard_arrow_up_rounded,
                    size: 18,
                    color: tokens.quranInk,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      l10n.quranStoryHint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Material(
            color: tokens.cardBackground,
            shape: RoundedRectangleBorder(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
              side: BorderSide(color: tokens.borderColor),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xs,
                AppSpacing.xs,
                AppSpacing.xs,
                AppSpacing.xs,
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: l10n.quranStoryPrevious,
                    onPressed: nav.isFirst ? null : nav.previous,
                    icon: const Icon(Icons.keyboard_arrow_up_rounded),
                  ),
                  if (positionLabel != null)
                    Text(
                      positionLabel!,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  Expanded(
                    child: nextText == null
                        ? const SizedBox(height: 48)
                        : InkWell(
                            onTap: nav.next,
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(
                              height: 48,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                ),
                                child: Align(
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: Text(
                                    look.display(nextText!),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textDirection: TextDirection.rtl,
                                    style: look
                                        .style(tokens.textMuted)
                                        .copyWith(fontSize: 18, height: 1.6),
                                  ),
                                ),
                              ),
                            ),
                          ),
                  ),
                  IconButton(
                    tooltip: l10n.quranStoryNext,
                    onPressed: nav.onFinish ? null : nav.next,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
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
                  backgroundColor: tokens.quranAccent,
                  foregroundColor: tokens.quranOnAccent,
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
