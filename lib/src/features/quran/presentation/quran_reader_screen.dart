import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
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
import '../domain/quran_display.dart';
import '../domain/quran_models.dart';
import '../domain/quran_reading_time.dart';
import 'quran_l10n.dart';
import 'quran_page_screen.dart';
import 'quran_story_screen.dart';
import 'widgets/quran_ayah_view.dart';
import 'widgets/quran_bookmark_list.dart';
import 'widgets/quran_keep_awake.dart';
import 'widgets/quran_sheets.dart';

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
  Timer? _saveTimer;
  Timer? _highlightTimer;
  int? _lastSaved;
  QuranData? _data;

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
    unawaited(
      ref
          .read(quranReaderStoreProvider)
          .saveLastRead(data.refAt(index), page: data.pageAt(index)),
    );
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
    final l10n = AppLocalizations.of(context);
    final app =
        ref.watch(arabicFontSettingsProvider).value ??
        ArabicFontSettings.defaults;
    final prefs =
        ref.watch(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
    final bookmarks = ref.watch(quranBookmarksProvider).value ?? const [];
    final bookmarked = {for (final b in bookmarks) data.indexOf(b.ref): b};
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
      bookmark: bookmarked[index],
      highlighted: index == _highlighted,
      current: prefs.focusLine ? _current : null,
      onRegister: _register,
      onUnregister: _unregister,
      onLongPress: () => showQuranAyahActions(
        context: context,
        ref: ref,
        ayah: data.refAt(index),
        text: data.textAt(index),
      ),
    );

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        backgroundColor: tokens.pageBackground,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 0,
        title: ValueListenableBuilder<int?>(
          valueListenable: _current,
          builder: (context, index, _) {
            final i = index ?? anchor;
            final surah = data.surahAt(i);
            return InkWell(
              onTap: () => _pickSurah(data),
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.quranSurahName(context.surahName(surah.number)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      range != null
                          ? context.rangeLabel(
                              QuranRange(
                                data.refAt(range.first),
                                data.refAt(range.last),
                              ),
                            )
                          : l10n.quranJuzPage(
                              context.qn(data.juzAt(i)),
                              context.qn(data.pageAt(i)),
                            ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(24),
          child: ValueListenableBuilder<int?>(
            valueListenable: _current,
            builder: (context, index, _) => _TimeLeftLine(
              data: data,
              index: index ?? anchor,
              rangeLast: range?.last,
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: l10n.quranStoryMode,
            icon: const Icon(Icons.view_day_outlined),
            onPressed: () {
              final at = data.refAt(_current.value ?? anchor);
              final open = _range;
              openQuranStory(
                context,
                open == null
                    ? quranSurahRange(data, at.surah)
                    : QuranRange(data.refAt(open.first), data.refAt(open.last)),
                start: at,
              );
            },
          ),
          IconButton(
            tooltip: l10n.quranPageMode,
            icon: const Icon(Icons.menu_book_outlined),
            onPressed: () async {
              final back = await openQuranPages(
                context,
                data.pageAt(_current.value ?? anchor),
                fromReader: true,
              );
              if (back != null && mounted) _jumpTo(back);
            },
          ),
          IconButton(
            tooltip: l10n.quranGoToPage,
            icon: const Icon(Icons.find_in_page_outlined),
            onPressed: () async {
              final page = await showQuranGoToPageDialog(context);
              if (page != null) {
                _jumpTo(data.pageStart(page), rememberBack: true);
              }
            },
          ),
          IconButton(
            tooltip: l10n.quranReaderSettings,
            icon: const Icon(Icons.text_fields_rounded),
            onPressed: () => showQuranReaderSettings(context),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: _backTo == null
          ? null
          : _BackPill(
              label: context.surahAyahLabel(data.refAt(_backTo!)),
              onBack: () => _jumpTo(data.refAt(_backTo!), rememberBack: true),
              onClose: () => setState(() => _backTo = null),
            ),
      body: NotificationListener<ScrollNotification>(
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
            const SliverToBoxAdapter(
              child: SizedBox(height: AppSpacing.xxl * 3),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: ValueListenableBuilder<int?>(
          valueListenable: _current,
          builder: (context, index, _) {
            final surah = data.surahAt(index ?? anchor).number;
            return Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      onPressed: surah > 1
                          ? () => _jumpTo(
                              QuranRef(surah - 1, 1),
                              rememberBack: true,
                            )
                          : null,
                      icon: const Icon(Icons.chevron_left_rounded),
                      label: Text(l10n.quranPreviousSurah),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.quranBookmarksTab,
                    icon: Icon(Icons.bookmarks_outlined, color: tokens.dua),
                    onPressed: () => _showBookmarks(data),
                  ),
                  Expanded(
                    child: TextButton(
                      onPressed: surah < QuranData.surahCount
                          ? () => _jumpTo(
                              QuranRef(surah + 1, 1),
                              rememberBack: true,
                            )
                          : null,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(child: Text(l10n.quranNextSurah)),
                          const Icon(Icons.chevron_right_rounded),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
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
    required this.bookmark,
    required this.highlighted,
    required this.onRegister,
    required this.onUnregister,
    required this.onLongPress,
    this.current,
    super.key,
  });

  final int index;
  final QuranData data;
  final QuranTextLook look;
  final QuranBookmark? bookmark;
  final bool highlighted;

  /// The ayah being read, for the focus tint; null = no focus tint.
  final ValueListenable<int?>? current;
  final void Function(int, BuildContext) onRegister;
  final void Function(int, BuildContext) onUnregister;
  final VoidCallback onLongPress;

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
            onLongPress: widget.onLongPress,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: ValueListenableBuilder<int?>(
              valueListenable: widget.current ?? _noFocus,
              builder: (context, current, child) => AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  color: widget.highlighted
                      ? tokens.dua.withValues(alpha: 0.14)
                      : current == index
                      ? tokens.dua.withValues(alpha: 0.07)
                      : markColor?.withValues(alpha: 0.06),
                  border: markColor == null
                      ? null
                      : BorderDirectional(
                          start: BorderSide(color: markColor, width: 3),
                        ),
                ),
                child: child,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  QuranAyahText(
                    text: parts.body,
                    number: ref.ayah,
                    look: widget.look,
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
                              color: tokens.dua,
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

/// "About N minutes to the end of the surah · M to the end of the juz",
/// or of the range being read.
class _TimeLeftLine extends StatelessWidget {
  const _TimeLeftLine({
    required this.data,
    required this.index,
    required this.rangeLast,
  });

  final QuranData data;
  final int index;
  final int? rangeLast;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final String text;
    final last = rangeLast;
    if (last != null) {
      text = l10n.quranTimeLeftRange(
        context.qn(quranMinutesBetween(data, index, last)),
      );
    } else {
      final ends = quranSectionEnds(data, index);
      text = [
        l10n.quranTimeLeftSurah(
          context.qn(quranMinutesBetween(data, index, ends.surahEnd)),
        ),
        if (ends.juzEnd != ends.surahEnd)
          l10n.quranTimeLeftJuz(
            context.qn(quranMinutesBetween(data, index, ends.juzEnd)),
          ),
      ].join(' · ');
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(
        tokens.pagePadding,
        0,
        tokens.pagePadding,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          Icon(Icons.schedule_rounded, size: 14, color: tokens.textMuted),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              text,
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
    final onAccent = Theme.of(context).colorScheme.onPrimary;
    return Material(
      color: tokens.primaryAccent,
      elevation: 3,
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
