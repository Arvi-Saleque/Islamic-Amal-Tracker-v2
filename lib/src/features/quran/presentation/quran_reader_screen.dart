import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_mark_palette.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/feedback/premium_error_card.dart';
import '../../../shared/widgets/feedback/premium_loading_card.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../settings/data/text_reading_settings_repository.dart';
import '../data/quran_reader_store.dart';
import '../data/quran_repository.dart';
import '../data/quran_translation_repository.dart';
import '../data/quran_word_meanings_repository.dart';
import '../domain/quran_display.dart';
import '../domain/quran_models.dart';
import '../domain/quran_playlist.dart';
import '../domain/quran_reading_time.dart';
import '../domain/quran_translation.dart';
import '../domain/quran_word_meanings.dart';
import 'quran_downloads_screen.dart';
import 'quran_audio_entry.dart';
import 'widgets/quran_add_to_playlist_sheet.dart';
import 'quran_l10n.dart';
import 'quran_note_editor_screen.dart';
import 'quran_page_screen.dart';
import 'quran_story_screen.dart';
import 'widgets/quran_audio_mini_player.dart';
import 'widgets/quran_ayah_menu.dart';
import 'widgets/quran_ayah_view.dart';
import 'widgets/quran_bookmark_actions.dart';
import 'widgets/quran_bookmark_list.dart';
import 'widgets/quran_keep_awake.dart';
import 'widgets/quran_footnote_view.dart';
import 'widgets/quran_highlight_sheet.dart';
import 'widgets/quran_look.dart';
import 'widgets/quran_reader_parts.dart';
import 'widgets/quran_sheets.dart';
import 'widgets/quran_surah_picker.dart';
import 'widgets/quran_tafsir_view.dart';
import 'widgets/quran_translation_view.dart';
import 'widgets/quran_word_view.dart';

/// The Arabic's look in the reader (and in the settings' preview).
QuranTextLook quranReaderTextLook(
  QuranReaderPrefs prefs,
  ArabicFontSettings app,
) => QuranTextLook(
  font: prefs.effectiveFont,
  fontSize: prefs.fontSizeOr(app),
  lineHeight: prefs.lineHeightOr(app),
);

/// How word by word shows: meanings on tap or always, their size, the
/// room between words.
typedef QuranWordLook = ({bool onTap, double size, QuranSpacing spacing});

QuranWordLook quranReaderWordLook(
  QuranReaderPrefs prefs,
  ArabicFontSettings app,
) => (
  onTap: prefs.wordMeaningsOnTap,
  size: prefs.wordMeaningSizeOr(app),
  spacing: prefs.wordSpacing ?? QuranSpacing.medium,
);

/// The top bar's height under the status bar, taller with larger text.
double _topBarHeight(BuildContext context) {
  final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
  return 76 + (scale - 1).clamp(0.0, 1.0) * 44;
}

/// The reading screen: the whole Quran, ayah after ayah (reflowed, not
/// the printed page; quran.md 4.3 A), opened at [start]. The printed
/// page's number, the juz and hizb show as thin lines where they begin.
///
/// Only the ayahs near the screen are built. The list grows both ways
/// from [start] (a CustomScrollView with a centre sliver), so any ayah
/// opens at once without measuring the ones before it.
///
/// The bars float over the text: reading down hides them (a thin
/// progress line stays), a tap on an empty space or reading up brings
/// them back, and the text never moves when they come and go.
///
/// With a [range] only those ayahs show, ending in a card that offers the
/// next ayah or the whole surah (either leaves the range). Reading a range
/// does not move "continue reading".
class QuranReaderScreen extends ConsumerStatefulWidget {
  const QuranReaderScreen({
    required this.start,
    this.highlight = false,
    this.range,
    super.key,
  });

  final QuranRef start;

  /// Read only these ayahs ("বাকারা ২৫৫-২৫৭").
  final QuranRange? range;

  /// Tint [start] for a few seconds (opened from search or a bookmark).
  final bool highlight;

  @override
  ConsumerState<QuranReaderScreen> createState() => _QuranReaderScreenState();
}

class _QuranReaderScreenState extends ConsumerState<QuranReaderScreen>
    with WidgetsBindingObserver {
  final _scrollController = ScrollController();
  final _viewportKey = GlobalKey();
  final _visible = <int, BuildContext>{};

  /// The ayah the list grows from; changes on a jump.
  int? _anchor;
  Key _centerKey = UniqueKey();
  int? _highlighted;

  /// The ayah at the top of the screen.
  final _current = ValueNotifier<int?>(null);

  /// Whether the top and bottom bars show; they hide while reading down.
  final _chrome = ValueNotifier<bool>(true);
  Timer? _saveTimer;
  Timer? _highlightTimer;
  int? _lastSaved;
  QuranData? _data;

  /// What the text looks like; when it changes the list is laid out again
  /// at the ayah being read, so the place is kept.
  String? _lookKey;

  /// Reading down hides the bars (the reader's setting).
  bool _hideBarsOnScroll = true;

  /// Read once while mounted: dispose saves the place too, and Riverpod
  /// does not allow `ref` there.
  QuranReaderStore? _store;

  /// The range being read, as indexes; null = the whole Quran.
  ({int first, int last})? _range;

  /// Where the reader was before the last jump (surah picker, bookmark,
  /// page number, next or previous surah): one tap goes back there.
  int? _backTo;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saveTimer?.cancel();
    _highlightTimer?.cancel();
    _saveNow();
    _scrollController.dispose();
    _current.dispose();
    _chrome.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _saveNow();
    }
  }

  void _init(QuranData data) {
    if (_anchor != null) return;
    _data = data;
    _store = ref.read(quranReaderStoreProvider);
    final range = widget.range;
    var start = data.clamp(widget.start);
    if (range != null) {
      final first = data.indexOf(range.start);
      final last = data.indexOf(range.end);
      _range = (first: first, last: last);
      final i = data.indexOf(start);
      if (i < first || i > last) start = range.start;
    }
    _anchor = data.indexOf(start);
    _current.value = _anchor;
    if (widget.highlight) _flash(_anchor!);
    // Opening counts as reading here (not inside a range).
    WidgetsBinding.instance.addPostFrameCallback((_) => _scheduleSave());
  }

  void _flash(int index) {
    _highlighted = index;
    _highlightTimer?.cancel();
    _highlightTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _highlighted = null);
    });
  }

  void _jumpTo(
    QuranRef ref, {
    bool highlight = false,
    bool rememberBack = false,
    bool quiet = false,
  }) {
    final data = _data;
    if (data == null) return;
    final index = data.indexOf(data.clamp(ref));
    final from = _current.value;
    if (!quiet) HapticFeedback.selectionClick();
    setState(() {
      if (rememberBack) {
        _backTo = from != null && (from - index).abs() > 1 ? from : null;
      }
      final range = _range;
      if (range != null && (index < range.first || index > range.last)) {
        _range = null;
      }
      _anchor = index;
      _centerKey = UniqueKey();
      _visible.clear();
      if (highlight) _flash(index);
    });
    _current.value = index;
    if (!quiet) _chrome.value = true;
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    _scheduleSave();
  }

  /// Scrolls so ayah [index] starts just under the top bar: smoothly when
  /// it is near, else by laying the list out again from it.
  void _goToAyah(int index) {
    final data = _data;
    if (data == null) return;
    final box = _visible[index]?.findRenderObject();
    final viewport = _viewportKey.currentContext?.findRenderObject();
    if (box is RenderBox &&
        box.attached &&
        box.hasSize &&
        viewport is RenderBox &&
        _scrollController.hasClients) {
      final y = box.localToGlobal(Offset.zero).dy;
      final top = viewport.localToGlobal(Offset.zero).dy + _topInset;
      final position = _scrollController.position;
      final target = (position.pixels + y - top).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      HapticFeedback.selectionClick();
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    _jumpTo(data.refAt(index));
  }

  /// How far below the screen's top the text starts: under the top bar
  /// when it shows, else under the thin progress line.
  double get _topInset {
    final top = MediaQuery.paddingOf(context).top;
    return _chrome.value ? top + _topBarHeight(context) : top + 4;
  }

  // ── which ayah is on screen ────────────────────────────────────────────

  void _register(int index, BuildContext context) => _visible[index] = context;

  void _unregister(int index, BuildContext context) {
    if (_visible[index] == context) _visible.remove(index);
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    if (notification is UserScrollNotification) {
      final direction = notification.direction;
      if (direction == ScrollDirection.reverse) {
        if (_hideBarsOnScroll) _chrome.value = false;
      } else if (direction == ScrollDirection.forward) {
        _chrome.value = true;
      }
    }
    if (notification is ScrollUpdateNotification ||
        notification is ScrollEndNotification) {
      _updateCurrent();
      _scheduleSave();
    }
    return false;
  }

  /// The ayah whose box crosses the top of the text (a little below it,
  /// so an ayah that has nearly scrolled off does not count).
  void _updateCurrent() {
    final viewport = _viewportKey.currentContext?.findRenderObject();
    if (viewport is! RenderBox || !viewport.hasSize) return;
    final top = viewport.localToGlobal(Offset.zero).dy + _topInset + 24;
    int? best;
    int? firstBelow;
    for (final entry in _visible.entries) {
      final box = entry.value.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      final y = box.localToGlobal(Offset.zero).dy;
      if (y <= top && y + box.size.height > top) {
        best = entry.key;
        break;
      }
      if (y > top && (firstBelow == null || entry.key < firstBelow)) {
        firstBelow = entry.key;
      }
    }
    final current = best ?? firstBelow;
    if (current != null && current != _current.value) _current.value = current;
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 3), _saveNow);
  }

  void _saveNow() {
    final data = _data;
    final index = _current.value;
    if (data == null || index == null || index == _lastSaved) return;
    if (_range != null) return;
    _lastSaved = index;
    // Fire and forget: this also runs from dispose.
    final store = _store;
    if (store == null) return;
    unawaited(store.saveLastRead(data.refAt(index), page: data.pageAt(index)));
  }

  /// Keeps the ayah being read at the top when the text's look changes
  /// (font, sizes, translations, word by word).
  void _keepPlace(String lookKey) {
    final before = _lookKey;
    _lookKey = lookKey;
    if (before == null || before == lookKey) return;
    final index = _current.value;
    final data = _data;
    if (index == null || data == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _jumpTo(data.refAt(index), quiet: true);
    });
  }

  // ── building ───────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) =>
      QuranKeepAwake(child: _buildState(context));

  Widget _buildState(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final dataAsync = ref.watch(quranDataProvider);

    return dataAsync.when(
      loading: () => Scaffold(
        backgroundColor: tokens.pageBackground,
        appBar: AppBar(backgroundColor: tokens.pageBackground),
        body: Padding(
          padding: EdgeInsets.all(tokens.pagePadding),
          child: PremiumLoadingCard(accentColor: tokens.dua),
        ),
      ),
      error: (error, _) => Scaffold(
        backgroundColor: tokens.pageBackground,
        appBar: AppBar(backgroundColor: tokens.pageBackground),
        body: Padding(
          padding: EdgeInsets.all(tokens.pagePadding),
          child: Column(
            children: [
              PremiumErrorCard(message: l10n.quranLoadError),
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                onPressed: () => ref.invalidate(quranDataProvider),
                child: Text(l10n.quranTryAgain),
              ),
            ],
          ),
        ),
      ),
      data: (data) {
        _init(data);
        return _buildReader(context, data);
      },
    );
  }

  Widget _buildReader(BuildContext context, QuranData data) {
    final tokens = context.tokens;
    final app =
        ref.watch(arabicFontSettingsProvider).value ??
        ArabicFontSettings.defaults;
    final prefs =
        ref.watch(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
    final bookmarks = ref.watch(quranBookmarksProvider).value ?? const [];
    final bookmarked = {for (final b in bookmarks) data.indexOf(b.ref): b};
    final highlightColors = ref.watch(quranHighlightColorsProvider);
    final noted = {
      for (final n in ref.watch(quranNotesProvider).value ?? const []) n.ref,
    };
    final translations = ref.watch(quranShownTranslationsProvider);
    final wordMeanings = prefs.wordByWord
        ? ref.watch(quranWordMeaningsProvider).value
        : null;
    _hideBarsOnScroll = prefs.hideBarsOnScroll;
    final wordLook = quranReaderWordLook(prefs, app);
    final look = quranReaderTextLook(prefs, app);
    _keepPlace(
      [
        look.font.id,
        look.fontSize,
        look.lineHeight,
        prefs.translationSize ?? app.effective.banglaSize,
        for (final t in translations) t.info.id,
        wordMeanings != null,
        prefs.translationLineHeight,
        if (wordMeanings != null) ...[
          wordLook.onTap,
          wordLook.size,
          wordLook.spacing.id,
        ],
        prefs.showAyahNumbers,
        prefs.showJuzPage,
        prefs.ayahDividers,
      ].join('|'),
    );
    final anchor = _anchor!;
    final range = _range;
    final first = range?.first ?? 0;
    final last = range?.last ?? data.ayahCount - 1;
    final media = MediaQuery.of(context);
    final topBar = media.padding.top + _topBarHeight(context);

    Widget item(int index) => QuranReaderAyahItem(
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
      bookmark: bookmarked[index],
      marks: true,
      highlightColor: highlightColors[data.refAt(index)],
      onNote: noted.contains(data.refAt(index))
          ? () => showQuranNoteSheet(context, data.refAt(index))
          : null,
      highlighted: index == _highlighted,
      current: prefs.focusLine ? _current : null,
      onRegister: _register,
      onUnregister: _unregister,
      onMenu: () => showQuranAyahMenu(
        context: context,
        ayah: data.refAt(index),
        index: index,
        look: look,
        range: switch (_range) {
          final r? => QuranRange(data.refAt(r.first), data.refAt(r.last)),
          null => null,
        },
      ),
      onBookmark: () => quranBookmarkTap(
        context,
        ref,
        data.refAt(index),
        lift: quranAyahNavBarRoom,
      ),
      onTafsir: () => showQuranTafsir(
        context: context,
        index: index,
        title: context.surahAyahLabel(data.refAt(index)),
      ),
      onWord: (word) => showQuranWordSheet(
        context: context,
        body: ayahDisplayParts(data, index).body,
        index: index,
        word: word,
        look: look,
        title: context.surahAyahLabel(data.refAt(index)),
      ),
    );

    final list = LayoutBuilder(
      builder: (context, constraints) =>
          NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: CustomScrollView(
              key: _viewportKey,
              controller: _scrollController,
              center: _centerKey,
              // The ayah opened starts under the top bar; the bar floats over
              // the text, so hiding it moves nothing.
              anchor: constraints.maxHeight > 0
                  ? (topBar / constraints.maxHeight).clamp(0.0, 0.5)
                  : 0,
              cacheExtent: 800,
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, i) => item(anchor - 1 - i),
                      childCount: anchor - first,
                    ),
                  ),
                ),
                SliverPadding(
                  key: _centerKey,
                  padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, i) => item(anchor + i),
                      childCount: last + 1 - anchor,
                    ),
                  ),
                ),
                if (range != null)
                  SliverPadding(
                    padding: EdgeInsets.all(tokens.pagePadding),
                    sliver: SliverToBoxAdapter(
                      child: _RangeEndCard(
                        hasNext: range.last + 1 < data.ayahCount,
                        onNext: () => _jumpTo(data.refAt(range.last + 1)),
                        onWholeSurah: () =>
                            _jumpTo(QuranRef(data.refAt(range.first).surah, 1)),
                      ),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: SizedBox(height: 120 + media.padding.bottom),
                ),
              ],
            ),
          ),
    );

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      // Recitation playing elsewhere stays in reach (audio UI Scene 12).
      bottomNavigationBar: const QuranMiniPlayerSlot(),
      body: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              // A tap that no word or button takes shows or hides the bars.
              behavior: HitTestBehavior.translucent,
              onTap: () => _chrome.value = !_chrome.value,
              child: list,
            ),
          ),
          // The status bar's strip and the thin progress line, always on
          // top of the text.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ValueListenableBuilder<int?>(
              valueListenable: _current,
              builder: (context, index, _) => _SlimTopLine(
                progress: _progress(data, index ?? anchor, range),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ValueListenableBuilder<bool>(
              valueListenable: _chrome,
              builder: (context, show, child) => IgnorePointer(
                ignoring: !show,
                child: AnimatedSlide(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  offset: show ? Offset.zero : const Offset(0, -1),
                  child: child,
                ),
              ),
              child: ValueListenableBuilder<int?>(
                valueListenable: _current,
                builder: (context, index, _) => _ReaderTopBar(
                  data: data,
                  index: index ?? anchor,
                  onSettings: () => showQuranReaderSettings(
                    context,
                    ayah: data.refAt(_current.value ?? anchor),
                  ),
                  range: range,
                  onPickSurah: () => _pickSurahOrAyah(data),
                  onPageMode: () async {
                    final back = await openQuranPages(
                      context,
                      data.pageAt(_current.value ?? anchor),
                      fromReader: true,
                    );
                    if (back != null && mounted) _jumpTo(back);
                  },
                  onStory: () {
                    final at = data.refAt(_current.value ?? anchor);
                    final open = _range;
                    openQuranStory(
                      context,
                      open == null
                          ? quranSurahRange(data, at.surah)
                          : QuranRange(
                              data.refAt(open.first),
                              data.refAt(open.last),
                            ),
                      start: at,
                    );
                  },
                  onGoToPage: () async {
                    final page = await showQuranGoToPageDialog(context);
                    if (page != null) {
                      _jumpTo(data.pageStart(page), rememberBack: true);
                    }
                  },
                  onBookmarks: () => _showBookmarks(data),
                  // Audio from the reader (Scene 01): the open range, else
                  // the surah on screen, from its start.
                  onListen: () {
                    final open = _range;
                    final at = data.refAt(_current.value ?? anchor);
                    unawaited(
                      listenQuranRange(
                        context,
                        range: open == null
                            ? quranSurahRange(data, at.surah)
                            : QuranRange(
                                data.refAt(open.first),
                                data.refAt(open.last),
                              ),
                      ),
                    );
                  },
                  onAddToPlaylist: () {
                    final open = _range;
                    final at = data.refAt(_current.value ?? anchor);
                    if (open == null) {
                      unawaited(
                        showQuranAddToPlaylistSheet(
                          context,
                          what: context.surahName(at.surah),
                          targets: [QuranPlaylistTarget.surah(at.surah)],
                        ),
                      );
                      return;
                    }
                    final r = QuranRange(
                      data.refAt(open.first),
                      data.refAt(open.last),
                    );
                    unawaited(
                      showQuranAddToPlaylistSheet(
                        context,
                        what: context.rangeLabel(r),
                        targets: [
                          if (r.start == r.end)
                            QuranPlaylistTarget.ayah(r.start)
                          else
                            QuranPlaylistTarget.range(r),
                        ],
                      ),
                    );
                  },
                  onPreviousSurah: () {
                    final surah = data.surahAt(_current.value ?? anchor).number;
                    if (surah > 1) {
                      _jumpTo(QuranRef(surah - 1, 1), rememberBack: true);
                    }
                  },
                  onNextSurah: () {
                    final surah = data.surahAt(_current.value ?? anchor).number;
                    if (surah < QuranData.surahCount) {
                      _jumpTo(QuranRef(surah + 1, 1), rememberBack: true);
                    }
                  },
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ValueListenableBuilder<bool>(
              valueListenable: _chrome,
              builder: (context, show, child) => IgnorePointer(
                ignoring: !show,
                child: AnimatedSlide(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  offset: show ? Offset.zero : const Offset(0, 1.4),
                  child: child,
                ),
              ),
              child: ValueListenableBuilder<int?>(
                valueListenable: _current,
                builder: (context, index, _) {
                  final i = index ?? anchor;
                  final surah = data.surahAt(i);
                  return QuranAyahNavBar(
                    ayah: data.refAt(i).ayah,
                    total: surah.ayahCount,
                    onPrevious: i > first ? () => _goToAyah(i - 1) : null,
                    onNext: i < last ? () => _goToAyah(i + 1) : null,
                    onPick: () => _pickAyah(data, i),
                  );
                },
              ),
            ),
          ),
          // The navigation bar's strip, so the text never runs under the
          // phone's own buttons while the reading bars are hidden.
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: QuranSystemBarStrip(top: false),
          ),
          if (_backTo != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 96 + media.padding.bottom,
              child: Center(
                child: _BackPill(
                  label: context.surahAyahLabel(data.refAt(_backTo!)),
                  onBack: () =>
                      _jumpTo(data.refAt(_backTo!), rememberBack: true),
                  onClose: () => setState(() => _backTo = null),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// The surah list; picking the surah being read opens its ayahs.
  Future<void> _pickSurahOrAyah(QuranData data) async {
    final index = _current.value ?? _anchor!;
    final current = data.surahAt(index).number;
    final picked = await showQuranSurahPicker(context, selected: current);
    if (picked == null || !mounted) return;
    if (picked == current) {
      await _pickAyah(data, index);
    } else {
      _jumpTo(QuranRef(picked, 1), rememberBack: true);
    }
  }

  /// The ayah grid of the surah being read (only the range's ayahs while
  /// reading one).
  Future<void> _pickAyah(QuranData data, int index) async {
    final surah = data.surahAt(index);
    final range = _range;
    int? from;
    int? to;
    if (range != null) {
      final a = data.refAt(range.first);
      final b = data.refAt(range.last);
      if (a.surah == surah.number) from = a.ayah;
      if (b.surah == surah.number) to = b.ayah;
    }
    final picked = await showQuranAyahNumberPicker(
      context: context,
      surah: surah,
      current: data.refAt(index).ayah,
      first: from ?? 1,
      last: to,
    );
    if (picked == null || !mounted) return;
    final target = data.indexOf(QuranRef(surah.number, picked));
    if ((target - index).abs() <= 3) {
      _goToAyah(target);
    } else {
      _jumpTo(data.refAt(target), rememberBack: true);
    }
  }

  Future<void> _showBookmarks(QuranData data) async {
    final picked = await showAppBottomSheet<QuranRef>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * 0.6,
        child: QuranBookmarkList(
          onOpen: (ref) => Navigator.of(sheetContext).pop(ref),
        ),
      ),
    );
    if (picked != null) {
      _jumpTo(picked, highlight: true, rememberBack: true);
    }
  }
}

/// One ayah with what goes before it: the surah's opening on its first
/// ayah, a line where a juz, hizb quarter or page begins. No card: the
/// number on the left, the Arabic, the translations, a light row of
/// tafsir, bookmark and menu, and a thin line under it.
class QuranReaderAyahItem extends StatefulWidget {
  const QuranReaderAyahItem({
    required this.index,
    required this.data,
    required this.look,
    required this.translations,
    required this.wordMeanings,
    required this.wordLook,
    required this.showNumber,
    required this.showJuzPage,
    required this.divider,
    required this.bookmark,
    required this.highlighted,
    required this.onRegister,
    required this.onUnregister,
    required this.onMenu,
    required this.onBookmark,
    required this.onTafsir,
    required this.onWord,
    this.current,
    this.arabicKey,
    this.translationsKey,
    this.marks = false,
    this.highlightColor,
    this.onNote,
    super.key,
  });

  /// Room for the reader's own marks (the highlight's tint and line):
  /// on in the reader, off in the settings' preview.
  final bool marks;

  /// The ayah's highlight colour (screen 04).
  final AppHighlightColor? highlightColor;

  /// Opens the ayah's note; null when it has none ("আমার নোট" hidden).
  final VoidCallback? onNote;

  /// Mark the Arabic and the translations, so the settings' preview can
  /// bring the part being changed into view.
  final Key? arabicKey;
  final Key? translationsKey;

  final int index;
  final QuranData data;
  final QuranTextLook look;

  /// Shown under the Arabic (the reader's settings).
  final List<QuranTranslation> translations;

  /// The meaning of each word, in word-by-word mode; null = the ayah as
  /// one text.
  final List<String?>? wordMeanings;

  /// How the words show in word-by-word mode.
  final QuranWordLook wordLook;

  /// The ayah's number beside it ("আয়াত নম্বর").
  final bool showNumber;

  /// The juz, hizb and page lines ("পারা ও পৃষ্ঠা নম্বর").
  final bool showJuzPage;

  /// A thin line under the ayah, else only space.
  final bool divider;
  final QuranBookmark? bookmark;
  final bool highlighted;

  /// The ayah being read, for the focus tint; null = no focus tint.
  final ValueListenable<int?>? current;
  final void Function(int, BuildContext) onRegister;
  final void Function(int, BuildContext) onUnregister;
  final VoidCallback onMenu;
  final VoidCallback onBookmark;
  final VoidCallback onTafsir;
  final Future<void> Function(int word) onWord;

  @override
  State<QuranReaderAyahItem> createState() => _AyahItemState();
}

class _AyahItemState extends State<QuranReaderAyahItem> {
  @override
  void initState() {
    super.initState();
    widget.onRegister(widget.index, context);
  }

  @override
  void didUpdateWidget(QuranReaderAyahItem old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      old.onUnregister(old.index, context);
      widget.onRegister(widget.index, context);
    }
  }

  @override
  void dispose() {
    widget.onUnregister(widget.index, context);
    super.dispose();
  }

  Widget _marked(Widget child) => !widget.marks
      ? child
      : QuranHighlightFrame(
          color: widget.highlightColor,
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.xs,
            AppSpacing.xs,
            AppSpacing.xs,
            AppSpacing.sm,
          ),
          child: child,
        );

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final data = widget.data;
    final index = widget.index;
    final ref = data.refAt(index);
    final parts = ayahDisplayParts(data, index);
    final boundary = data.boundaryAt(index);
    final bookmark = widget.bookmark;
    final markColor = bookmark == null
        ? null
        : quranBookmarkMark(tokens, bookmark);

    final meanings = widget.wordMeanings;
    final Widget arabic = meanings != null
        ? QuranWordByWordText(
            words: quranAyahWords(parts.body, meanings),
            number: ref.ayah,
            look: widget.look,
            showNumber: false,
            onWordTap: widget.onWord,
            meaningsOnTap: widget.wordLook.onTap,
            meaningSize: widget.wordLook.size,
            spacing: widget.wordLook.spacing,
          )
        : QuranAyahText(
            text: parts.body,
            number: ref.ayah,
            look: widget.look,
            showNumber: false,
            onWordTap: widget.onWord,
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showJuzPage && !boundary.isEmpty)
          QuranBoundaryLine(boundary: boundary),
        if (ref.ayah == 1)
          QuranSurahIntro(
            surah: data.surah(ref.surah),
            look: widget.look,
            bismillah: parts.bismillah,
          ),
        Semantics(
          label: context.surahAyahLabel(ref),
          child: GestureDetector(
            onLongPress: () {
              HapticFeedback.mediumImpact();
              widget.onMenu();
            },
            child: ListenableBuilder(
              listenable: widget.current ?? _noFocus,
              builder: (context, child) {
                final focused = widget.current?.value == index;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    color: widget.highlighted
                        ? tokens.quranAccent.withValues(alpha: 0.14)
                        : focused
                        ? tokens.quranFocusTint
                        : tokens.quranAccent.withValues(alpha: 0),
                  ),
                  child: child,
                );
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _marked(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (widget.showNumber)
                          Row(
                            key: widget.arabicKey,
                            textDirection: TextDirection.ltr,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              QuranAyahNumberColumn(
                                number: ref.ayah,
                                look: widget.look,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(child: arabic),
                            ],
                          )
                        else
                          KeyedSubtree(key: widget.arabicKey, child: arabic),
                        QuranAyahTranslations(
                          key: widget.translationsKey,
                          index: index,
                          translations: widget.translations,
                          inReader: true,
                        ),
                      ],
                    ),
                  ),
                  if (data.isSajdaAt(index) ||
                      (bookmark?.label ?? '') != '' ||
                      widget.onNote != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: Wrap(
                        spacing: AppSpacing.sm,
                        children: [
                          if (data.isSajdaAt(index))
                            _Tag(
                              icon: Icons.south_rounded,
                              text: l10n.quranSajdaHint,
                              color: tokens.quranInk,
                            ),
                          if (widget.onNote != null)
                            QuranNoteTag(onTap: widget.onNote!),
                          if (bookmark != null && bookmark.label.isNotEmpty)
                            _Tag(
                              icon: Icons.bookmark_rounded,
                              text: bookmark.label,
                              color: markColor!,
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: AppSpacing.xs),
                  QuranAyahFooter(
                    bookmarked: bookmark != null,
                    bookmarkColor: markColor,
                    onTafsir: widget.onTafsir,
                    onBookmark: widget.onBookmark,
                    onMore: widget.onMenu,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (widget.divider)
          Divider(color: tokens.dividerColor, height: AppSpacing.md)
        else
          const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

/// After the last ayah of a range: done, and where to go on.
class _RangeEndCard extends StatelessWidget {
  const _RangeEndCard({
    required this.hasNext,
    required this.onNext,
    required this.onWholeSurah,
  });

  final bool hasNext;
  final VoidCallback onNext;
  final VoidCallback onWholeSurah;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Padding(
        padding: EdgeInsets.all(tokens.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Icons.check_circle_rounded, color: tokens.success, size: 32),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.quranRangeDone,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (hasNext)
              FilledButton(
                onPressed: onNext,
                child: Text(l10n.quranRangeContinue),
              ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              onPressed: onWholeSurah,
              child: Text(l10n.quranRangeWholeSurah),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(context.tokens.pillRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: AppSpacing.xs),
          Text(
            text,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Listened to by ayahs when the focus tint is off: never changes.
final ValueListenable<int?> _noFocus = ValueNotifier<int?>(null);

/// "সূরা শেষ হতে ~N মিনিট" for the nearer of the surah's and the juz's
/// end, or the range's end.
String _timeLeft(
  BuildContext context,
  QuranData data,
  int index,
  ({int first, int last})? range,
) {
  final l10n = AppLocalizations.of(context);
  if (range != null) {
    return l10n.quranTimeLeftRange(
      context.qn(quranMinutesBetween(data, index, range.last)),
    );
  }
  final ends = quranSectionEnds(data, index);
  if (ends.juzEnd < ends.surahEnd) {
    return l10n.quranTimeLeftJuz(
      context.qn(quranMinutesBetween(data, index, ends.juzEnd)),
    );
  }
  return l10n.quranTimeLeftSurah(
    context.qn(quranMinutesBetween(data, index, ends.surahEnd)),
  );
}

/// How far into the surah (or the range) [index] is, 0 to 1.
double _progress(QuranData data, int index, ({int first, int last})? range) {
  if (range != null) {
    final span = range.last - range.first + 1;
    return ((index - range.first + 1) / span).clamp(0.0, 1.0);
  }
  final surah = data.surahAt(index);
  return ((index - surah.startIndex + 1) / surah.ayahCount).clamp(0.0, 1.0);
}

/// While the bars are hidden: the status bar's strip and a thin progress
/// line, so the page stays quiet.
class _SlimTopLine extends StatelessWidget {
  const _SlimTopLine({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return ColoredBox(
      color: tokens.pageBackground,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 3,
              color: tokens.quranAccent,
              backgroundColor: tokens.borderColor,
            ),
          ),
        ),
      ),
    );
  }
}

/// The reader's top bar: back, the surah (tap to change the surah or
/// ayah) with its juz and page, reading mode, reading settings and the
/// surah's menu; under it how far into the surah the reader is and about
/// how long the rest takes.
class _ReaderTopBar extends StatelessWidget {
  const _ReaderTopBar({
    required this.data,
    required this.index,
    required this.range,
    required this.onSettings,
    required this.onPickSurah,
    required this.onPageMode,
    required this.onStory,
    required this.onGoToPage,
    required this.onBookmarks,
    required this.onListen,
    required this.onAddToPlaylist,
    required this.onPreviousSurah,
    required this.onNextSurah,
  });

  final QuranData data;
  final int index;
  final ({int first, int last})? range;
  final VoidCallback onSettings;
  final VoidCallback onPickSurah;
  final VoidCallback onPageMode;
  final VoidCallback onStory;
  final VoidCallback onGoToPage;
  final VoidCallback onBookmarks;
  final VoidCallback onListen;
  final VoidCallback onAddToPlaylist;
  final VoidCallback onPreviousSurah;
  final VoidCallback onNextSurah;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final surah = data.surahAt(index);
    final range = this.range;
    final subtitle = range != null
        ? context.rangeLabel(
            QuranRange(data.refAt(range.first), data.refAt(range.last)),
          )
        : l10n.quranJuzPage(
            context.qn(data.juzAt(index)),
            context.qn(data.pageAt(index)),
          );
    PopupMenuItem<VoidCallback> menuItem(
      VoidCallback action,
      IconData icon,
      String text,
    ) => PopupMenuItem(
      value: action,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon),
        title: Text(text),
      ),
    );

    return Material(
      color: tokens.pageBackground,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: _topBarHeight(context),
          child: Column(
            children: [
              Expanded(
                child: Row(
                  children: [
                    IconButton(
                      tooltip: l10n.quranBack,
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: Icon(
                        Icons.arrow_back_rounded,
                        color: tokens.textPrimary,
                      ),
                    ),
                    Expanded(
                      child: Semantics(
                        button: true,
                        hint: l10n.quranPickSurahOrAyah,
                        child: InkWell(
                          onTap: onPickSurah,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xs,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        context.surahName(surah.number),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.titleLarge
                                            ?.copyWith(
                                              color: tokens.textPrimary,
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.expand_more_rounded,
                                      color: tokens.textPrimary,
                                    ),
                                  ],
                                ),
                                Text(
                                  subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: tokens.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    PopupMenuButton<VoidCallback>(
                      tooltip: l10n.quranReadingMode,
                      icon: Icon(
                        Icons.menu_book_outlined,
                        color: tokens.textPrimary,
                      ),
                      onSelected: (action) => action(),
                      itemBuilder: (context) => [
                        menuItem(
                          onPageMode,
                          Icons.auto_stories_outlined,
                          l10n.quranPageMode,
                        ),
                        menuItem(
                          onStory,
                          Icons.view_day_outlined,
                          l10n.quranStoryMode,
                        ),
                      ],
                    ),
                    IconButton(
                      tooltip: l10n.quranReaderSettings,
                      onPressed: onSettings,
                      icon: Text(
                        'Aa',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    PopupMenuButton<VoidCallback>(
                      tooltip: l10n.quranMore,
                      icon: Icon(
                        Icons.more_vert_rounded,
                        color: tokens.textPrimary,
                      ),
                      onSelected: (action) => action(),
                      itemBuilder: (context) => [
                        menuItem(
                          onListen,
                          Icons.headphones_rounded,
                          range != null
                              ? l10n.quranListenThisRange
                              : l10n.quranListenThisSurah,
                        ),
                        menuItem(
                          onAddToPlaylist,
                          Icons.playlist_add_rounded,
                          range != null
                              ? l10n.quranPlaylistAddRange
                              : l10n.quranPlaylistAddSurah,
                        ),
                        if (surah.number > 1)
                          menuItem(
                            onPreviousSurah,
                            Icons.skip_previous_outlined,
                            l10n.quranPreviousSurah,
                          ),
                        if (surah.number < QuranData.surahCount)
                          menuItem(
                            onNextSurah,
                            Icons.skip_next_outlined,
                            l10n.quranNextSurah,
                          ),
                        menuItem(
                          onGoToPage,
                          Icons.find_in_page_outlined,
                          l10n.quranGoToPage,
                        ),
                        menuItem(
                          onBookmarks,
                          Icons.bookmarks_outlined,
                          l10n.quranBookmarksTab,
                        ),
                        menuItem(
                          () => openQuranDownloads(context),
                          Icons.download_for_offline_outlined,
                          l10n.quranDownloads,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value: _progress(data, index, range),
                          minHeight: 4,
                          color: tokens.quranAccent,
                          backgroundColor: tokens.borderColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        _timeLeft(context, data, index, range),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: tokens.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// After a jump: back to where the reader was, or close.
class _BackPill extends StatelessWidget {
  const _BackPill({
    required this.label,
    required this.onBack,
    required this.onClose,
  });

  final String label;
  final VoidCallback onBack;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final onAccent = tokens.quranOnAccent;
    return Material(
      color: tokens.quranAccent,
      elevation: 2,
      shape: const StadiumBorder(),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: onBack,
            customBorder: const StadiumBorder(),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.xs,
                AppSpacing.sm,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.undo_rounded, size: 18, color: onAccent),
                  const SizedBox(width: AppSpacing.xs),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 220),
                    child: Text(
                      l10n.quranGoBack(label),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(
                        context,
                      ).textTheme.labelLarge?.copyWith(color: onAccent),
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: l10n.close,
            icon: Icon(Icons.close_rounded, size: 18, color: onAccent),
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}
