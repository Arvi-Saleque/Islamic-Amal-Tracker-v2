import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../settings/data/text_reading_settings_repository.dart';
import '../data/quran_download_store.dart';
import '../data/quran_reader_store.dart';
import '../data/quran_repository.dart';
import '../domain/quran_display.dart';
import '../domain/quran_models.dart';
import 'quran_l10n.dart';
import 'widgets/quran_ayah_menu.dart';
import 'widgets/quran_ayah_view.dart';
import 'widgets/quran_footnote_view.dart';
import 'widgets/quran_look.dart';
import 'widgets/quran_reader_parts.dart';
import 'widgets/quran_tafsir_view.dart';
import 'widgets/quran_translation_view.dart';

/// The whole tafsir of one ayah (or of the ayahs explained with it), on a
/// page of its own, read like a book: the book's name at the top (tap to
/// switch, the ayah stays), the ayah and its translation folded away
/// until asked for, the text in regular weight, and the previous or next
/// ayah's tafsir at the foot. Scrolling down hides the top and foot;
/// scrolling up brings them back. Switching books and back returns to
/// where that book was being read. Back returns the ayah shown last.
class QuranTafsirScreen extends ConsumerStatefulWidget {
  const QuranTafsirScreen({required this.index, super.key});

  /// The ayah, as an index in the Quran's order.
  final int index;

  @override
  ConsumerState<QuranTafsirScreen> createState() => _QuranTafsirScreenState();
}

class _QuranTafsirScreenState extends ConsumerState<QuranTafsirScreen> {
  late int _index = widget.index;
  bool _ayahOpen = false;
  bool _controls = true;
  final _scroll = ScrollController();

  /// Where each book was being read, on this ayah.
  final _offsets = <String, double>{};
  String? _tafsirId;

  /// The floating bars' real heights, once laid out.
  double? _headerHeight;
  double? _footerHeight;

  void _setHeader(double h) {
    if (mounted && h != _headerHeight) setState(() => _headerHeight = h);
  }

  void _setFooter(double h) {
    if (mounted && h != _footerHeight) setState(() => _footerHeight = h);
  }

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final id = _tafsirId;
      if (id != null && _scroll.hasClients) _offsets[id] = _scroll.offset;
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _go(int index) {
    setState(() {
      _index = index;
      _controls = true;
      _offsets.clear();
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  /// A new book on the same ayah: back to where it was read, else the top.
  void _bookChanged(String id) {
    final previous = _tafsirId;
    _tafsirId = id;
    if (previous == null || previous == id) return;
    final offset = _offsets[id] ?? 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.jumpTo(offset.clamp(0, _scroll.position.maxScrollExtent));
      _offsets[id] = _scroll.offset;
    });
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n is! UserScrollNotification) return false;
    if (n.direction == ScrollDirection.reverse && _controls) {
      setState(() => _controls = false);
    } else if (n.direction == ScrollDirection.forward && !_controls) {
      setState(() => _controls = true);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final data = ref.watch(quranDataProvider).value;
    final current = quranCurrentTafsir(ref);
    _bookChanged(current.id);
    final status = ref.watch(quranDownloadsProvider).value?[current.id];
    final text = status is QuranDownloaded
        ? ref.watch(quranDownloadedTextProvider(current.id))
        : null;
    final tafsir = text?.value;
    final group = tafsir?.groupAt(_index) ?? (first: _index, last: _index);
    final top = MediaQuery.paddingOf(context).top;
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final barHeight = 68 + (scale - 1).clamp(0.0, 1.0) * 40;

    if (data == null) {
      return Scaffold(
        backgroundColor: tokens.pageBackground,
        appBar: AppBar(backgroundColor: tokens.pageBackground),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final ref0 = data.refAt(_index);
    final surah = data.surah(ref0.surah);
    final firstRef = data.refAt(group.first);
    final lastRef = data.refAt(group.last);
    final ayahLabel = group.first == group.last
        ? l10n.quranAyahN(context.qn(firstRef.ayah))
        : l10n.quranFindRangeShortMany(
            context.qn(firstRef.ayah),
            context.qn(lastRef.ayah),
          );
    final subtitle = '${context.surahName(surah.number)} • $ayahLabel';
    final style = quranLongTextStyle(context, ref);
    const side = 20.0;

    final body = <Widget>[
      _AyahCard(
        first: group.first,
        last: group.last,
        open: _ayahOpen,
        onToggle: () => setState(() => _ayahOpen = !_ayahOpen),
      ),
      const SizedBox(height: AppSpacing.lg),
    ];
    if (text == null) {
      body.add(QuranTafsirNotReady(item: current));
    } else if (tafsir != null) {
      body.addAll([
        Text(
          quranTafsirCredit(context, current, loaded: tafsir),
          style: theme.textTheme.labelMedium?.copyWith(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        for (final p in quranParagraphs(tafsir.textAt(_index)))
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.lg),
            child: QuranTafsirParagraph(
              text: p,
              languageCode: current.languageCode,
              style: style,
            ),
          ),
        if (tafsir.footnoteAt(_index) case final note?) ...[
          Divider(color: tokens.dividerColor, height: AppSpacing.xl),
          Text(
            l10n.quranFootnotes,
            style: theme.textTheme.titleSmall?.copyWith(
              color: tokens.quranInk,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          QuranNoteBody(
            text: note,
            languageCode: current.languageCode,
            style: style?.copyWith(
              color: tokens.textSecondary,
              fontSize: (style.fontSize ?? 16) * 0.92,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ]);
    } else if (text.hasError) {
      body.add(
        Text(
          l10n.quranTafsirLoadError,
          style: TextStyle(color: tokens.textSecondary),
        ),
      );
    } else {
      body.add(
        const Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    final previous = group.first > 0
        ? (tafsir?.groupAt(group.first - 1).first ?? group.first - 1)
        : null;
    final next = group.last + 1 < data.ayahCount ? group.last + 1 : null;

    return PopScope<int>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_index);
      },
      child: Scaffold(
        backgroundColor: tokens.pageBackground,
        body: Stack(
          children: [
            NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () {
                  if (!_controls) setState(() => _controls = true);
                },
                child: ListView(
                  controller: _scroll,
                  // Under the floating bars, at their real height, so
                  // nothing starts hidden beneath them.
                  padding: EdgeInsets.fromLTRB(
                    side,
                    (_headerHeight ?? top + barHeight) + AppSpacing.lg,
                    side,
                    (_footerHeight ??
                            72 + MediaQuery.paddingOf(context).bottom) +
                        AppSpacing.lg,
                  ),
                  children: body,
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: AnimatedSlide(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                offset: _controls ? Offset.zero : const Offset(0, -1),
                child: QuranSizeReporter(
                  onHeight: _setHeader,
                  child: Material(
                    color: tokens.pageBackground,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: tokens.dividerColor),
                        ),
                      ),
                      child: Padding(
                        padding: EdgeInsets.only(top: top),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: barHeight),
                          child: Row(
                            children: [
                              IconButton(
                                tooltip: l10n.quranBack,
                                onPressed: () =>
                                    Navigator.of(context).pop(_index),
                                icon: Icon(
                                  Icons.arrow_back_rounded,
                                  color: tokens.quranInk,
                                ),
                              ),
                              Expanded(
                                child: Semantics(
                                  button: true,
                                  label:
                                      '${l10n.quranTafsirPick}: '
                                      '${current.name(locale)}',
                                  child: InkWell(
                                    key: const ValueKey('quran-tafsir-title'),
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.md,
                                    ),
                                    onTap: () => showQuranTafsirSelect(
                                      context: context,
                                      index: _index,
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                current.name(locale),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme
                                                    .textTheme
                                                    .titleLarge
                                                    ?.copyWith(
                                                      color: tokens.textPrimary,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                              ),
                                            ),
                                            Icon(
                                              Icons.expand_more_rounded,
                                              color: tokens.quranInk,
                                            ),
                                          ],
                                        ),
                                        Text(
                                          subtitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: tokens.textSecondary,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              QuranTextSizeButton(
                                onPressed: () =>
                                    showQuranLongTextSettings(context),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AnimatedSlide(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                offset: _controls ? Offset.zero : const Offset(0, 1.3),
                child: QuranSizeReporter(
                  onHeight: _setFooter,
                  child: QuranPrevNextBar(
                    previousLabel: l10n.quranPrevAyah,
                    nextLabel: l10n.quranNextAyah,
                    middle: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          ayahLabel,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: tokens.textPrimary,
                          ),
                        ),
                        Icon(
                          Icons.arrow_drop_down_rounded,
                          color: tokens.textSecondary,
                        ),
                      ],
                    ),
                    onPrevious: previous == null ? null : () => _go(previous),
                    onNext: next == null ? null : () => _go(next),
                    onMiddle: () async {
                      final picked = await showQuranAyahNumberPicker(
                        context: context,
                        surah: surah,
                        current: firstRef.ayah,
                      );
                      if (picked != null) {
                        _go(data.indexOf(QuranRef(surah.number, picked)));
                      }
                    },
                  ),
                ),
              ),
            ),
            // The phone's own bars stay clear of the text, even while the
            // reading bars are hidden.
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: QuranSystemBarStrip(top: true),
            ),
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: QuranSystemBarStrip(top: false),
            ),
          ],
        ),
      ),
    );
  }
}

/// "আয়াত ও অর্থ": the ayahs being explained with the reader's primary
/// translation; tap the title to fold it away.
class _AyahCard extends ConsumerWidget {
  const _AyahCard({
    required this.first,
    required this.last,
    required this.open,
    required this.onToggle,
  });

  final int first;
  final int last;
  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final data = ref.watch(quranDataProvider).value!;
    final app =
        ref.watch(arabicFontSettingsProvider).value ??
        ArabicFontSettings.defaults;
    final prefs =
        ref.watch(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
    final look = QuranTextLook(
      font: prefs.effectiveFont,
      fontSize: (prefs.fontSizeOr(app) * 0.85).clamp(22.0, 40.0),
      lineHeight: prefs.lineHeightOr(app),
    );
    final translation = quranPrimaryTranslation(ref);
    final style = quranTranslationStyle(context, ref);
    // A long group (Ibn Kathir explains up to 20 together) shows its first
    // ayahs; the rest are in the reader.
    final shownLast = (first + 4 < last) ? first + 4 : last;

    return Container(
      decoration: BoxDecoration(
        color: tokens.quranSoft,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: tokens.quranAccent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  Icon(Icons.menu_book_outlined, color: tokens.quranInk),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      l10n.quranAyahAndTranslationShow,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: tokens.quranInk,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.expand_more_rounded,
                      color: tokens.quranInk,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: !open
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Divider(
                          color: tokens.quranInk.withValues(alpha: 0.25),
                          height: 1,
                        ),
                        for (var i = first; i <= shownLast; i++) ...[
                          const SizedBox(height: AppSpacing.sm),
                          QuranAyahText(
                            text: ayahDisplayParts(data, i).body,
                            number: data.refAt(i).ayah,
                            look: look,
                            showNumber: first != last,
                          ),
                          if (translation != null)
                            Text.rich(
                              quranRichText(translation.textAt(i)),
                              locale: Locale(translation.info.languageCode),
                              style: style,
                            ),
                        ],
                        if (shownLast < last)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.sm),
                            child: Text(
                              l10n.quranFindRangeShortMany(
                                context.qn(data.refAt(shownLast + 1).ayah),
                                context.qn(data.refAt(last).ayah),
                              ),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: tokens.textSecondary,
                              ),
                            ),
                          ),
                        if (translation != null)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.sm),
                            child: Text(
                              quranTranslationCredit(
                                context,
                                translation.info,
                                version: translation.version,
                              ),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: tokens.textSecondary,
                              ),
                            ),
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
