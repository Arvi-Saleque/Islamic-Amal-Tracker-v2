import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../settings/data/text_reading_settings_repository.dart';
import '../../data/quran_reader_store.dart';
import '../../data/quran_repository.dart';
import '../../data/quran_translation_repository.dart';
import '../../data/quran_word_meanings_repository.dart';
import '../../domain/quran_display.dart';
import '../../domain/quran_models.dart';
import '../quran_l10n.dart';
import '../quran_reader_screen.dart';
import 'quran_footnote_view.dart';
import 'quran_look.dart';
import 'quran_word_view.dart';

/// The part of the preview a change is about.
enum QuranPreviewFocus { arabic, translation, words, divider, meta }

/// The reading settings' live preview (Step 04D): the ayah being read and
/// the next ones, drawn by the reader's own ayah widget with the settings
/// as they stand now (the draft), so what shows here is what the reader
/// will show. It scrolls on its own; [focus] brings the part being
/// changed into view, moving only when that part is not already in view
/// (a slider dragged on does not make the text jump).
///
/// Small, it starts at the ayah being read, with the ayahs of its printed
/// page before it (so the page and juz lines can be shown) and two after
/// it. [full] shows it on the whole screen: that ayah and the next nine.
///
/// Nothing here saves anything: no place read, no bookmark. Tapping a
/// word or a note mark opens it as in the reader; the menu, bookmark and
/// tafsir buttons do nothing here.
class QuranSettingsPreview extends ConsumerStatefulWidget {
  const QuranSettingsPreview({
    required this.ayah,
    this.focus,
    this.full = false,
    this.onExpand,
    this.onCollapse,
    super.key,
  });

  final QuranRef ayah;
  final ValueListenable<QuranPreviewFocus?>? focus;
  final bool full;
  final VoidCallback? onExpand;
  final VoidCallback? onCollapse;

  @override
  ConsumerState<QuranSettingsPreview> createState() =>
      _QuranSettingsPreviewState();
}

class _QuranSettingsPreviewState extends ConsumerState<QuranSettingsPreview> {
  final _scroll = ScrollController();
  final _centerKey = UniqueKey();
  final _items = <int, GlobalKey>{};
  final _arabicKey = GlobalKey();
  final _translationsKey = GlobalKey();
  ValueNotifier<int?>? _tint;
  Timer? _revealTimer;

  /// What the last build showed.
  ({QuranData data, int current, int first, int last})? _shown;

  @override
  void initState() {
    super.initState();
    widget.focus?.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(QuranSettingsPreview old) {
    super.didUpdateWidget(old);
    if (old.focus != widget.focus) {
      old.focus?.removeListener(_onFocus);
      widget.focus?.addListener(_onFocus);
    }
  }

  @override
  void dispose() {
    widget.focus?.removeListener(_onFocus);
    _revealTimer?.cancel();
    _scroll.dispose();
    _tint?.dispose();
    super.dispose();
  }

  GlobalKey _item(int index) => _items.putIfAbsent(index, GlobalKey.new);

  void _onFocus() {
    final focus = widget.focus?.value;
    if (focus == null) return;
    // After the draft has reached the preview and been laid out.
    _revealTimer?.cancel();
    _revealTimer = Timer(const Duration(milliseconds: 80), () {
      if (mounted) _reveal(focus);
    });
  }

  void _reveal(QuranPreviewFocus focus) {
    final shown = _shown;
    if (shown == null || !_scroll.hasClients) return;
    BuildContext? target;
    double? alignment;
    switch (focus) {
      case QuranPreviewFocus.arabic || QuranPreviewFocus.words:
        target = _arabicKey.currentContext;
      case QuranPreviewFocus.translation:
        target = _translationsKey.currentContext ?? _arabicKey.currentContext;
      case QuranPreviewFocus.divider:
        // The end of this ayah and the start of the next, together: the
        // line between them at 40 % of the preview.
        final box = _items[shown.current]?.currentContext?.findRenderObject();
        final viewport = box == null
            ? null
            : RenderAbstractViewport.maybeOf(box);
        if (box is RenderBox && box.attached && viewport != null) {
          final position = _scroll.position;
          final end = viewport.getOffsetToReveal(box, 1).offset;
          final to = (end + position.viewportDimension * 0.6).clamp(
            position.minScrollExtent,
            position.maxScrollExtent,
          );
          if ((to - position.pixels).abs() > 2) {
            _scroll.animateTo(
              to,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
            );
          }
          return;
        }
      case QuranPreviewFocus.meta:
        for (var i = shown.first; i <= shown.last; i++) {
          if (!shown.data.boundaryAt(i).isEmpty) {
            target = _items[i]?.currentContext;
            alignment = 0.02;
            break;
          }
        }
    }
    target ??= _arabicKey.currentContext;
    if (target == null) return;
    final box = target.findRenderObject();
    if (box is! RenderBox || !box.attached) return;
    if (alignment == null && _inView(box)) return;
    Scrollable.ensureVisible(
      target,
      alignment: alignment ?? 0.02,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  /// [box] is wholly on screen (or fills it).
  bool _inView(RenderBox box) {
    final viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport == null) return true;
    final position = _scroll.position;
    final atTop = viewport.getOffsetToReveal(box, 0).offset;
    final atBottom = viewport.getOffsetToReveal(box, 1).offset;
    if (atTop < atBottom) {
      // Taller than the preview: its start must show.
      return (position.pixels - atTop).abs() < 2;
    }
    return position.pixels >= atBottom - 1 && position.pixels <= atTop + 1;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final data = ref.watch(quranDataProvider).value;
    final Widget body;
    if (data == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      body = _list(context, data);
    }
    final shown = _shown;
    final subtitle = shown == null
        ? ''
        : widget.full
        ? context.rangeLabel(
            QuranRange(
              shown.data.refAt(shown.current),
              shown.data.refAt(shown.last),
            ),
          )
        : quranAyahSubtitle(context, ref, shown.current);
    final header = _PreviewHeader(
      subtitle: subtitle,
      full: widget.full,
      onToggle: widget.full ? widget.onCollapse : widget.onExpand,
    );
    if (!widget.full) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          Expanded(child: body),
        ],
      );
    }
    final l10n = AppLocalizations.of(context);
    return Material(
      color: tokens.pageBackground,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SafeArea(bottom: false, child: header),
          Divider(color: tokens.dividerColor, height: 1),
          Expanded(child: body),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                20,
                AppSpacing.sm,
                20,
                AppSpacing.md,
              ),
              child: QuranSheetButton(
                label: l10n.quranBackToSettings,
                icon: Icons.arrow_back_rounded,
                onPressed: widget.onCollapse,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _list(BuildContext context, QuranData data) {
    final tokens = context.tokens;
    final app =
        ref.watch(arabicFontSettingsProvider).value ??
        ArabicFontSettings.defaults;
    final prefs =
        ref.watch(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
    final translations = ref.watch(quranShownTranslationsProvider);
    final wordMeanings = prefs.wordByWord
        ? ref.watch(quranWordMeaningsProvider).value
        : null;
    final look = quranReaderTextLook(prefs, app);
    final wordLook = quranReaderWordLook(prefs, app);
    final current = data.indexOf(data.clamp(widget.ayah));
    final first = widget.full
        ? current
        : math.min(current, data.indexOf(data.pageStart(data.pageAt(current))));
    final last = math.min(current + (widget.full ? 9 : 2), data.ayahCount - 1);
    _shown = (data: data, current: current, first: first, last: last);
    final tint = _tint ??= ValueNotifier<int?>(current);

    Widget item(int index) => KeyedSubtree(
      key: _item(index),
      child: QuranReaderAyahItem(
        key: ValueKey(index),
        index: index,
        data: data,
        look: look,
        translations: translations,
        wordMeanings: wordMeanings?.at(index),
        wordLook: wordLook,
        showNumber: prefs.showAyahNumbers,
        showJuzPage: prefs.showJuzPage,
        divider: prefs.ayahDividers,
        bookmark: null,
        highlighted: false,
        current: prefs.focusLine ? tint : null,
        arabicKey: index == current ? _arabicKey : null,
        translationsKey: index == current ? _translationsKey : null,
        onRegister: (_, _) {},
        onUnregister: (_, _) {},
        onMenu: () {},
        onBookmark: () {},
        onTafsir: () {},
        onWord: (word) => showQuranWordSheet(
          context: context,
          body: ayahDisplayParts(data, index).body,
          index: index,
          word: word,
          look: look,
          title: context.surahAyahLabel(data.refAt(index)),
        ),
      ),
    );

    final padding = EdgeInsets.symmetric(horizontal: tokens.pagePadding);
    return CustomScrollView(
      controller: _scroll,
      center: _centerKey,
      cacheExtent: 2000,
      slivers: [
        SliverPadding(
          padding: padding,
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, i) => item(current - 1 - i),
              childCount: current - first,
            ),
          ),
        ),
        SliverPadding(
          key: _centerKey,
          padding: padding,
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, i) => item(current + i),
              childCount: last + 1 - current,
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
      ],
    );
  }
}

/// "প্রিভিউ", the surah and ayah under it, and the button that opens the
/// preview full screen or brings it back (← too, when full).
class _PreviewHeader extends StatelessWidget {
  const _PreviewHeader({
    required this.subtitle,
    required this.full,
    required this.onToggle,
  });

  final String subtitle;
  final bool full;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        full ? AppSpacing.xs : tokens.pagePadding,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          if (full)
            IconButton(
              tooltip: l10n.quranBack,
              onPressed: onToggle,
              icon: Icon(Icons.arrow_back_rounded, color: tokens.quranInk),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.quranPreview,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
              ],
            ),
          ),
          IconButton.outlined(
            tooltip: full ? l10n.quranPreviewCollapse : l10n.quranPreviewExpand,
            onPressed: onToggle,
            style: IconButton.styleFrom(
              foregroundColor: tokens.quranInk,
              side: BorderSide(
                color: tokens.quranAccent.withValues(alpha: 0.6),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
            ),
            icon: Icon(
              full ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded,
            ),
          ),
        ],
      ),
    );
  }
}
