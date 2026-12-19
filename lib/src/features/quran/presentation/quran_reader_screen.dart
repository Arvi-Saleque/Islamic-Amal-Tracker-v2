import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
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
import '../domain/quran_reading_time.dart';
import '../domain/quran_translation.dart';
import '../domain/quran_word_meanings.dart';
import 'quran_downloads_screen.dart';
import 'quran_l10n.dart';
import 'quran_page_screen.dart';
import 'quran_share_image.dart';
import 'quran_story_screen.dart';
import 'widgets/quran_ayah_view.dart';
import 'widgets/quran_bookmark_list.dart';
import 'widgets/quran_keep_awake.dart';
import 'widgets/quran_look.dart';
import 'widgets/quran_sheets.dart';
import 'widgets/quran_translation_view.dart';
import 'widgets/quran_word_view.dart';

/// The reading screen: the whole Quran, ayah after ayah (reflowed, not
/// the printed page; quran.md 4.3 A), opened at [start]. The printed
/// page's number, the juz and hizb show as thin lines where they begin.
///
/// Only the ayahs near the screen are built. The list grows both ways
/// from [start] (a CustomScrollView with a centre sliver), so any ayah
/// opens at once without measuring the ones before it.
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

  /// Tint [start] for a moment (opened from search or a bookmark).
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

  /// The ayah tapped, which shows its own buttons; null = none.
  final _selected = ValueNotifier<int?>(null);
  Timer? _saveTimer;
  Timer? _highlightTimer;
  int? _lastSaved;
  QuranData? _data;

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
    _selected.dispose();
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
    _highlightTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _highlighted = null);
    });
  }

  void _jumpTo(
    QuranRef ref, {
    bool highlight = false,
    bool rememberBack = false,
  }) {
    final data = _data;
    if (data == null) return;
    final index = data.indexOf(data.clamp(ref));
    final from = _current.value;
    HapticFeedback.selectionClick();
    setState(() {
      if (rememberBack) {
        _backTo = from != null && (from - index).abs() > 1 ? from : null;
      }
      _range = null;
      _anchor = index;
      _centerKey = UniqueKey();
      _visible.clear();
      if (highlight) _flash(index);
    });
    _current.value = index;
    _chrome.value = true;
    _selected.value = null;
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    _scheduleSave();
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
        _chrome.value = false;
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

  /// The ayah whose box crosses the top of the list (a little below it, so
  /// an ayah that has nearly scrolled off does not count).
  void _updateCurrent() {
    final viewport = _viewportKey.currentContext?.findRenderObject();
    if (viewport is! RenderBox || !viewport.hasSize) return;
    final top = viewport.localToGlobal(Offset.zero).dy + 24;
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
    final translations = ref.watch(quranShownTranslationsProvider);
    final wordMeanings = prefs.wordByWord
        ? ref.watch(quranWordMeaningsProvider).value
        : null;
    final look = QuranTextLook(
      font: prefs.effectiveFont,
      fontSize: prefs.fontSizeOr(app),
      lineHeight: app.effective.lineHeight < 2.0
          ? 2.0
          : app.effective.lineHeight,
    );
    final anchor = _anchor!;
    final range = _range;
    final first = range?.first ?? 0;
    final last = range?.last ?? data.ayahCount - 1;

    Widget item(int index) => _AyahItem(
      key: ValueKey(index),
      index: index,
      data: data,
      look: look,
      translations: translations,
      wordMeanings: wordMeanings?.at(index),
      bookmark: bookmarked[index],
      highlighted: index == _highlighted,
      current: prefs.focusLine ? _current : null,
      selected: _selected,
      onRegister: _register,
      onUnregister: _unregister,
      onTap: () {
        HapticFeedback.selectionClick();
        _selected.value = _selected.value == index ? null : index;
      },
      onLongPress: () => _more(data, index),
      onBookmark: () => _toggleBookmark(data, index, bookmarked[index]),
      onPicture: () => openQuranAyahImage(context, data.refAt(index)),
      onCopy: () => _copy(data, index),
      onWords: () => showQuranWordMeanings(
        context: context,
        body: ayahDisplayParts(data, index).body,
        index: index,
        title: context.surahAyahLabel(data.refAt(index)),
        look: look,
      ),
      onMore: () => _more(data, index),
    );

    final list = NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: CustomScrollView(
        key: _viewportKey,
        controller: _scrollController,
        center: _centerKey,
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
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxl * 3)),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: Stack(
        children: [
          Column(
            children: [
              ValueListenableBuilder<bool>(
                valueListenable: _chrome,
                builder: (context, show, child) =>
                    _Collapsible(show: show, child: child!),
                child: ValueListenableBuilder<int?>(
                  valueListenable: _current,
                  builder: (context, index, _) => _ReaderTopBar(
                    data: data,
                    index: index ?? anchor,
                    range: range,
                    onPickSurah: () => _pickSurah(data),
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
                  ),
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: _chrome,
                builder: (context, show, child) =>
                    _Collapsible(show: !show, child: child!),
                child: ValueListenableBuilder<int?>(
                  valueListenable: _current,
                  builder: (context, index, _) => _SlimTopLine(
                    data: data,
                    index: index ?? anchor,
                    range: range,
                  ),
                ),
              ),
              Expanded(child: list),
              ValueListenableBuilder<bool>(
                valueListenable: _chrome,
                builder: (context, show, child) => _Collapsible(
                  show: show,
                  alignment: Alignment.topCenter,
                  child: child!,
                ),
                child: ValueListenableBuilder<int?>(
                  valueListenable: _current,
                  builder: (context, index, _) {
                    final i = index ?? anchor;
                    final surah = data.surahAt(i).number;
                    return _ReaderBottomBar(
                      surah: surah,
                      ayah: data.refAt(i).ayah,
                      ayahTotal: data.surah(surah).ayahCount,
                      onPrevious: surah > 1
                          ? () => _jumpTo(
                              QuranRef(surah - 1, 1),
                              rememberBack: true,
                            )
                          : null,
                      onNext: surah < QuranData.surahCount
                          ? () => _jumpTo(
                              QuranRef(surah + 1, 1),
                              rememberBack: true,
                            )
                          : null,
                    );
                  },
                ),
              ),
            ],
          ),
          if (_backTo != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 96 + MediaQuery.paddingOf(context).bottom,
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

  void _more(QuranData data, int index) => showQuranAyahActions(
    context: context,
    ref: ref,
    ayah: data.refAt(index),
    text: data.textAt(index),
    index: index,
  );

  Future<void> _toggleBookmark(
    QuranData data,
    int index,
    QuranBookmark? bookmark,
  ) async {
    final l10n = AppLocalizations.of(context);
    final store = ref.read(quranReaderStoreProvider);
    HapticFeedback.lightImpact();
    if (bookmark == null) {
      await store.addBookmark(data.refAt(index));
    } else {
      await store.removeBookmark(data.refAt(index));
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            bookmark == null
                ? l10n.quranBookmarkAdded
                : l10n.quranBookmarkRemoved,
          ),
        ),
      );
  }

  Future<void> _copy(QuranData data, int index) async {
    final l10n = AppLocalizations.of(context);
    await Clipboard.setData(
      ClipboardData(
        text: quranCopyText(context, data.refAt(index), data.textAt(index)),
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.quranCopied)));
  }

  Future<void> _pickSurah(QuranData data) async {
    final picked = await showAppBottomSheet<int>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetContext) {
        final l10n = AppLocalizations.of(sheetContext);
        final tokens = sheetContext.tokens;
        final current = data.surahAt(_current.value ?? _anchor!).number;
        return SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * 0.75,
          child: ListView.builder(
            itemCount: data.surahs.length,
            itemBuilder: (context, i) {
              final s = data.surahs[i];
              return ListTile(
                selected: s.number == current,
                selectedColor: tokens.dua,
                leading: Text(
                  context.qn(s.number),
                  style: TextStyle(color: tokens.textSecondary),
                ),
                title: Text(context.surahName(s.number)),
                subtitle: Text(l10n.quranAyahCount(context.qn(s.ayahCount))),
                trailing: Text(
                  s.nameAr,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(fontFamily: 'Hafs', fontSize: 20),
                ),
                onTap: () => Navigator.of(context).pop(s.number),
              );
            },
          ),
        );
      },
    );
    if (picked != null) _jumpTo(QuranRef(picked, 1), rememberBack: true);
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

/// One ayah with what goes before it: the surah's heading on its first
/// ayah, a line where a juz, hizb quarter or page begins.
class _AyahItem extends StatefulWidget {
  const _AyahItem({
    required this.index,
    required this.data,
    required this.look,
    required this.translations,
    required this.wordMeanings,
    required this.bookmark,
    required this.highlighted,
    required this.selected,
    required this.onRegister,
    required this.onUnregister,
    required this.onTap,
    required this.onLongPress,
    required this.onBookmark,
    required this.onPicture,
    required this.onCopy,
    required this.onWords,
    required this.onMore,
    this.current,
    super.key,
  });

  final int index;
  final QuranData data;
  final QuranTextLook look;

  /// Shown under the Arabic (the reader's settings).
  final List<QuranTranslation> translations;

  /// The meaning of each word, in word-by-word mode; null = the ayah as
  /// one text.
  final List<String?>? wordMeanings;
  final QuranBookmark? bookmark;
  final bool highlighted;

  /// The ayah being read, for the focus tint; null = no focus tint.
  final ValueListenable<int?>? current;
  final ValueListenable<int?> selected;
  final void Function(int, BuildContext) onRegister;
  final void Function(int, BuildContext) onUnregister;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onBookmark;
  final VoidCallback onPicture;
  final VoidCallback onCopy;
  final VoidCallback onWords;
  final VoidCallback onMore;

  @override
  State<_AyahItem> createState() => _AyahItemState();
}

class _AyahItemState extends State<_AyahItem> {
  @override
  void initState() {
    super.initState();
    widget.onRegister(widget.index, context);
  }

  @override
  void didUpdateWidget(_AyahItem old) {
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
        : quranBookmarkColor(tokens, bookmark.color);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!boundary.isEmpty) QuranBoundaryLine(boundary: boundary),
        if (ref.ayah == 1)
          QuranSurahHeader(
            surah: data.surah(ref.surah),
            look: widget.look,
            bismillah: parts.bismillah,
          ),
        Semantics(
          label: context.surahAyahLabel(ref),
          child: InkWell(
            onTap: widget.onTap,
            onLongPress: widget.onLongPress,
            borderRadius: BorderRadius.circular(16),
            child: ListenableBuilder(
              listenable: Listenable.merge([
                widget.current ?? _noFocus,
                widget.selected,
              ]),
              builder: (context, child) {
                final selected = widget.selected.value == index;
                final focused = widget.current?.value == index;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  margin: const EdgeInsets.symmetric(vertical: 2),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: widget.highlighted
                        ? tokens.quranAccent.withValues(alpha: 0.16)
                        : selected
                        ? tokens.quranAccent.withValues(alpha: 0.12)
                        : focused
                        ? tokens.quranFocusTint
                        : markColor?.withValues(alpha: 0.06),
                    border: markColor == null
                        ? null
                        : BorderDirectional(
                            start: BorderSide(color: markColor, width: 3),
                          ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      child!,
                      AnimatedSize(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOut,
                        alignment: Alignment.topCenter,
                        child: selected
                            ? _AyahActions(
                                label: context.refLabel(ref),
                                bookmarked: bookmark != null,
                                onBookmark: widget.onBookmark,
                                onPicture: widget.onPicture,
                                onCopy: widget.onCopy,
                                onWords: widget.onWords,
                                onMore: widget.onMore,
                              )
                            : const SizedBox(width: double.infinity),
                      ),
                    ],
                  ),
                );
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.wordMeanings case final meanings?)
                    QuranWordByWordText(
                      words: quranAyahWords(parts.body, meanings),
                      number: ref.ayah,
                      look: widget.look,
                    )
                  else
                    QuranAyahText(
                      text: parts.body,
                      number: ref.ayah,
                      look: widget.look,
                    ),
                  QuranAyahTranslations(
                    index: index,
                    translations: widget.translations,
                  ),
                  if (data.isSajdaAt(index) || bookmark != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: Wrap(
                        spacing: AppSpacing.sm,
                        children: [
                          if (data.isSajdaAt(index))
                            _Tag(
                              icon: Icons.south_rounded,
                              text: l10n.quranSajdaHint,
                              color: tokens.quranInk,
                            ),
                          if (bookmark != null)
                            _Tag(
                              icon: Icons.bookmark_rounded,
                              text: bookmark.label.isEmpty
                                  ? l10n.quranBookmarksTab
                                  : bookmark.label,
                              color: markColor!,
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The tapped ayah's own buttons: keep (bookmark), picture, copy, more.
class _AyahActions extends StatelessWidget {
  const _AyahActions({
    required this.label,
    required this.bookmarked,
    required this.onBookmark,
    required this.onPicture,
    required this.onCopy,
    required this.onWords,
    required this.onMore,
  });

  final String label;
  final bool bookmarked;
  final VoidCallback onBookmark;
  final VoidCallback onPicture;
  final VoidCallback onCopy;
  final VoidCallback onWords;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget action(IconData icon, String text, VoidCallback onTap) =>
        TextButton.icon(
          onPressed: onTap,
          style: TextButton.styleFrom(
            foregroundColor: tokens.textPrimary,
            minimumSize: const Size(48, 44),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          ),
          icon: Icon(icon, size: 18),
          label: Text(text),
        );
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.xs),
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: tokens.borderColor)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                color: tokens.quranInk,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          action(
            bookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
            bookmarked ? l10n.quranKept : l10n.quranKeep,
            onBookmark,
          ),
          IconButton(
            tooltip: l10n.quranPicture,
            onPressed: onPicture,
            icon: const Icon(Icons.image_outlined, size: 18),
          ),
          IconButton(
            tooltip: l10n.quranWordMeanings,
            onPressed: onWords,
            icon: const Icon(Icons.translate_rounded, size: 18),
          ),
          IconButton(
            tooltip: l10n.quranCopyShort,
            onPressed: onCopy,
            icon: const Icon(Icons.copy_rounded, size: 18),
          ),
          IconButton(
            tooltip: l10n.quranMore,
            onPressed: onMore,
            icon: const Icon(Icons.more_horiz_rounded),
          ),
        ],
      ),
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

/// Slides its child away (to zero height) when [show] turns false.
class _Collapsible extends StatelessWidget {
  const _Collapsible({
    required this.show,
    required this.child,
    this.alignment = Alignment.bottomCenter,
  });

  final bool show;
  final Widget child;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: AnimatedAlign(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      alignment: alignment,
      heightFactor: show ? 1 : 0,
      child: child,
    ),
  );
}

/// The reader's top bar: back, the surah (tap to pick another), page
/// mode, reading settings and a menu; under it how far into the surah
/// the reader is and about how long the rest takes.
class _ReaderTopBar extends StatelessWidget {
  const _ReaderTopBar({
    required this.data,
    required this.index,
    required this.range,
    required this.onPickSurah,
    required this.onPageMode,
    required this.onStory,
    required this.onGoToPage,
    required this.onBookmarks,
  });

  final QuranData data;
  final int index;
  final ({int first, int last})? range;
  final VoidCallback onPickSurah;
  final VoidCallback onPageMode;
  final VoidCallback onStory;
  final VoidCallback onGoToPage;
  final VoidCallback onBookmarks;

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
    return Material(
      color: tokens.cardBackground,
      child: SafeArea(
        bottom: false,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: tokens.borderColor)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xs,
              AppSpacing.xs,
              AppSpacing.xs,
              0,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: l10n.quranBack,
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const BackButtonIcon(),
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: onPickSurah,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                context.surahName(surah.number),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: tokens.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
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
                    IconButton(
                      tooltip: l10n.quranPageMode,
                      onPressed: onPageMode,
                      icon: Icon(
                        Icons.menu_book_outlined,
                        color: tokens.textPrimary,
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.quranReaderSettings,
                      onPressed: () => showQuranReaderSettings(context),
                      icon: Text(
                        'Aa',
                        style: theme.textTheme.titleMedium?.copyWith(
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
                        PopupMenuItem(
                          value: onStory,
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.view_day_outlined),
                            title: Text(l10n.quranStoryMode),
                          ),
                        ),
                        PopupMenuItem(
                          value: onGoToPage,
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.find_in_page_outlined),
                            title: Text(l10n.quranGoToPage),
                          ),
                        ),
                        PopupMenuItem(
                          value: onBookmarks,
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.bookmarks_outlined),
                            title: Text(l10n.quranBookmarksTab),
                          ),
                        ),
                        PopupMenuItem(
                          value: () => openQuranDownloads(context),
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(
                              Icons.download_for_offline_outlined,
                            ),
                            title: Text(l10n.quranDownloads),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.xs,
                    AppSpacing.md,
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
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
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
      ),
    );
  }
}

/// While the bars are hidden: a thin progress line and where the reader
/// is, faint, so the page stays quiet.
class _SlimTopLine extends StatelessWidget {
  const _SlimTopLine({
    required this.data,
    required this.index,
    required this.range,
  });

  final QuranData data;
  final int index;
  final ({int first, int last})? range;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          LinearProgressIndicator(
            value: _progress(data, index, range),
            minHeight: 3,
            color: tokens.quranAccent,
            backgroundColor: tokens.borderColor,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Text(
              [
                context.surahName(data.surahAt(index).number),
                l10n.quranPageNumber(context.qn(data.pageAt(index))),
                _timeLeft(context, data, index, range),
              ].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: tokens.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

/// Previous and next surah by name, with the ayah being read between.
class _ReaderBottomBar extends StatelessWidget {
  const _ReaderBottomBar({
    required this.surah,
    required this.ayah,
    required this.ayahTotal,
    required this.onPrevious,
    required this.onNext,
  });

  final int surah;
  final int ayah;
  final int ayahTotal;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final style = TextButton.styleFrom(
      foregroundColor: tokens.textSecondary,
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
    );
    return Material(
      color: tokens.cardBackground,
      child: SafeArea(
        top: false,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: tokens.borderColor)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: onPrevious == null
                        ? const SizedBox.shrink()
                        : TextButton.icon(
                            style: style,
                            onPressed: onPrevious,
                            icon: const Icon(Icons.chevron_left_rounded),
                            label: Text(
                              context.surahName(surah - 1),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                  ),
                ),
                Text(
                  l10n.quranAyahOfTotal(
                    context.qn(ayah),
                    context.qn(ayahTotal),
                  ),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: onNext == null
                        ? const SizedBox.shrink()
                        : TextButton(
                            style: style,
                            onPressed: onNext,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    context.surahName(surah + 1),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const Icon(Icons.chevron_right_rounded),
                              ],
                            ),
                          ),
                  ),
                ),
              ],
            ),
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
