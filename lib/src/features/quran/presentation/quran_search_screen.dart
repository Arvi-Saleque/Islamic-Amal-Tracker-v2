import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../data/quran_download_store.dart';
import '../data/quran_reader_store.dart';
import '../data/quran_repository.dart';
import '../data/quran_topics_provider.dart';
import '../data/quran_translation_repository.dart';
import '../domain/quran_download.dart';
import '../domain/quran_find.dart';
import '../domain/quran_meaning_search.dart';
import '../domain/quran_models.dart';
import '../domain/quran_search.dart';
import '../domain/quran_translation.dart';
import 'quran_downloads_screen.dart';
import 'quran_l10n.dart';
import 'quran_navigation.dart';
import 'quran_open.dart';
import 'quran_page_screen.dart';
import 'quran_story_screen.dart';
import 'widgets/quran_ayah_select.dart';
import 'widgets/quran_ayah_view.dart';
import 'widgets/quran_bookmark_actions.dart';
import 'widgets/quran_find_filter.dart';
import 'widgets/quran_find_results.dart';
import 'widgets/quran_index_tiles.dart';
import 'widgets/quran_look.dart';
import 'widgets/quran_range_picker.dart';
import 'widgets/quran_state_views.dart';
import 'widgets/quran_topic_section.dart';

/// Opens the Quran search over the whole app (the bottom bar hides).
Future<void> openQuranSearch(BuildContext context) => Navigator.of(
  context,
  rootNavigator: true,
).push(MaterialPageRoute<void>(builder: (_) => const QuranSearchScreen()));

/// The word search, picking ayahs for collection [collectionId].
Future<void> openQuranSearchToCollect(
  BuildContext context,
  String collectionId,
) => Navigator.of(context, rootNavigator: true).push(
  MaterialPageRoute<void>(
    builder: (_) => QuranSearchScreen(collectId: collectionId),
  ),
);

/// "কুরআনে অনুসন্ধান": two tabs. "শব্দ দিয়ে খুঁজুন" finds surah names,
/// Arabic words and words of the translation as the user types, with a
/// filter (surah, para, translator, whole words). "আয়াত বাছুন" opens a
/// surah's ayahs by number. Each tab keeps its own state, and both stay as
/// they were when the user comes back from the reader.
class QuranSearchScreen extends ConsumerStatefulWidget {
  const QuranSearchScreen({this.collectId, super.key});

  /// Screen 08's "কুরআন সার্চ থেকে": the word search only, and each found
  /// ayah's button adds it to (or takes it out of) this collection.
  final String? collectId;

  @override
  ConsumerState<QuranSearchScreen> createState() => _QuranSearchScreenState();
}

class _QuranSearchScreenState extends ConsumerState<QuranSearchScreen> {
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();
  final _wordScroll = ScrollController();
  Timer? _debounce;
  String _query = '';
  int _tab = 0;
  QuranFindFilter _filter = QuranFindFilter.none;
  bool _showAllRecent = false;

  QuranSearch? _search;
  final _meaningSearch = QuranMeaningSearch();
  String? _resultKey;
  QuranSearchResult? _resultCache;
  String? _meaningKey;
  QuranMeaningResult? _meaningCache;

  static final _arabic = RegExp('[\u0600-\u06FF]');

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    final text = _searchController.text.trim();
    if (text == _query) {
      _debounce?.cancel();
      setState(() {});
      return;
    }
    // The clear button shows at once; the search waits for a pause, and
    // only the newest text is searched.
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _query = _searchController.text.trim());
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    _wordScroll.dispose();
    super.dispose();
  }

  /// Runs [text] now (a recent search, a quick search or the keyboard's
  /// search key) and keeps it among the recent searches.
  void _runNow(String text) {
    final query = text.trim();
    if (_searchController.text != text) {
      _searchController.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
    _debounce?.cancel();
    _searchFocus.unfocus();
    setState(() => _query = query);
    if (_wordScroll.hasClients) _wordScroll.jumpTo(0);
    _remember(query);
  }

  void _remember([String? query]) {
    final text = (query ?? _searchController.text).trim();
    if (text.isEmpty) return;
    ref.read(quranReaderStoreProvider).addRecentSearch(text);
  }

  void _clear() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() => _query = '');
    _searchFocus.requestFocus();
  }

  /// Opens [at] in the reader; the search stays as it is for Back.
  void _open(QuranRef at, {bool highlight = true}) {
    _searchFocus.unfocus();
    _remember();
    openQuranReader(context, at, highlight: highlight);
  }

  void _setTab(int tab) {
    if (tab == _tab) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tab = tab);
  }

  Future<void> _openFilter(QuranData data) async {
    _searchFocus.unfocus();
    final picked = await showQuranFindFilterSheet(
      context,
      data: data,
      current: _filter,
    );
    if (picked == null || !mounted) return;
    _setFilter(picked);
  }

  void _setFilter(QuranFindFilter filter) {
    setState(() => _filter = filter);
    if (_wordScroll.hasClients) _wordScroll.jumpTo(0);
  }

  /// The bookmark button (screen 01's rules); while picking for a
  /// collection, adds the ayah to it or takes it out.
  Future<void> _toggleBookmark(QuranRef at, bool marked) async {
    final collect = widget.collectId;
    if (collect == null) {
      await quranBookmarkTap(context, ref, at);
      return;
    }
    final l10n = AppLocalizations.of(context);
    final store = ref.read(quranReaderStoreProvider);
    if (marked) {
      await store.removeFromCollection(collect, at);
    } else {
      await store.addToCollection(collect, [at]);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            marked
                ? l10n.quranRemovedFromCollection
                : l10n.quranAddedToCollection(context.qn(1)),
          ),
        ),
      );
  }

  Future<void> _clearRecent(List<String> previous) async {
    final l10n = AppLocalizations.of(context);
    final store = ref.read(quranReaderStoreProvider);
    await store.clearRecentSearches();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.quranFindHistoryCleared),
          action: SnackBarAction(
            label: l10n.quranFindUndo,
            onPressed: () => store.restoreRecentSearches(previous),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final dataState = ref.watch(quranDataProvider);
    final data = dataState.value;
    if (data != null && _search?.data != data) {
      _search = QuranSearch(data);
      _resultKey = null;
    }
    final collecting = widget.collectId == null
        ? null
        : (ref.watch(quranCollectionsProvider).value ?? const [])
              .where((c) => c.id == widget.collectId)
              .firstOrNull;
    final tab = widget.collectId == null ? _tab : 0;
    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSpacing.xs,
                AppSpacing.sm,
                tokens.pagePadding,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: l10n.quranBack,
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const BackButtonIcon(),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      collecting == null
                          ? l10n.quranFindTitle
                          : l10n.quranAddToNamed(collecting.name),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (widget.collectId == null)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
                child: _ModeTabs(
                  selected: _tab,
                  labels: [l10n.quranFindByWord, l10n.quranFindByAyah],
                  onSelect: _setTab,
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: data == null
                  ? Padding(
                      padding: EdgeInsets.all(tokens.pagePadding),
                      child: dataState.hasError
                          ? QuranStateCard(
                              icon: Icons.error_outline_rounded,
                              title: l10n.quranFindError,
                              actionLabel: l10n.quranFindRetry,
                              onAction: () => ref.invalidate(quranDataProvider),
                            )
                          : const Center(child: CircularProgressIndicator()),
                    )
                  : IndexedStack(
                      index: tab,
                      sizing: StackFit.expand,
                      children: [
                        _wordTab(context, data),
                        QuranAyahSelect(data: data),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _wordTab(BuildContext context, QuranData data) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final typing = _searchController.text.isNotEmpty;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: tokens.borderColor),
    );
    final filterOn = !_filter.isDefault;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  focusNode: _searchFocus,
                  autofocus: true,
                  textInputAction: TextInputAction.search,
                  onSubmitted: _runNow,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: tokens.textPrimary),
                  decoration: InputDecoration(
                    hintText: l10n.quranFindHint,
                    hintMaxLines: 1,
                    filled: true,
                    fillColor: tokens.cardBackground,
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: tokens.textSecondary,
                    ),
                    suffixIcon: typing
                        ? IconButton(
                            tooltip: l10n.quranFindClear,
                            onPressed: _clear,
                            icon: Icon(
                              Icons.close_rounded,
                              color: tokens.textSecondary,
                            ),
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.md,
                    ),
                    border: border,
                    enabledBorder: border,
                    focusedBorder: border.copyWith(
                      borderSide: BorderSide(
                        color: tokens.quranAccent,
                        width: 1.4,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Badge(
                isLabelVisible: filterOn,
                smallSize: 10,
                backgroundColor: tokens.quranAccent,
                child: SizedBox.square(
                  dimension: 56,
                  child: IconButton.outlined(
                    tooltip: filterOn
                        ? '${l10n.quranFindFilter} · ${l10n.quranFindFiltersOn}'
                        : l10n.quranFindFilter,
                    onPressed: () => _openFilter(data),
                    style: IconButton.styleFrom(
                      backgroundColor: filterOn
                          ? tokens.quranSoft
                          : tokens.cardBackground,
                      side: BorderSide(
                        color: filterOn
                            ? tokens.quranAccent
                            : tokens.borderColor,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    icon: Icon(
                      Icons.tune_rounded,
                      color: filterOn ? tokens.quranInk : tokens.textPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (filterOn)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: QuranActiveFilterChips(
              filter: _filter,
              onChanged: _setFilter,
            ),
          ),
        Expanded(
          child: CustomScrollView(
            controller: _wordScroll,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              if (_query.isEmpty)
                ..._startSlivers(context)
              else
                ..._resultSlivers(context, data),
              const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
            ],
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // Before anything is typed

  List<Widget> _startSlivers(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final recent = ref.watch(quranRecentSearchesProvider).value ?? const [];
    const firstRecent = 4;
    final shownRecent = _showAllRecent
        ? recent
        : recent.take(firstRecent).toList();
    final topics = ref.watch(quranTopicAyahsProvider);
    return [
      if (recent.isNotEmpty) ...[
        SliverToBoxAdapter(
          child: QuranFindSectionTitle(
            title: l10n.quranFindRecent,
            padding: EdgeInsetsDirectional.fromSTEB(
              tokens.pagePadding,
              AppSpacing.md,
              AppSpacing.xs,
              0,
            ),
            trailing: TextButton(
              onPressed: () => _clearRecent(recent),
              style: TextButton.styleFrom(
                foregroundColor: tokens.readableOn(
                  tokens.quranAccent,
                  tokens.pageBackground,
                ),
                minimumSize: const Size(48, 48),
              ),
              child: Text(l10n.quranFindClearAll),
            ),
          ),
        ),
        SliverList.builder(
          itemCount: shownRecent.length,
          itemBuilder: (context, i) => _RecentRow(
            query: shownRecent[i],
            onTap: () => _runNow(shownRecent[i]),
            onRemove: () => ref
                .read(quranReaderStoreProvider)
                .removeRecentSearch(shownRecent[i]),
          ),
        ),
        if (recent.length > firstRecent)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () =>
                      setState(() => _showAllRecent = !_showAllRecent),
                  style: TextButton.styleFrom(
                    foregroundColor: tokens.textSecondary,
                    minimumSize: const Size(48, 48),
                  ),
                  child: Text(
                    _showAllRecent
                        ? l10n.quranFindShowLess
                        : l10n.quranFindShowAll,
                  ),
                ),
              ),
            ),
          ),
      ],
      SliverToBoxAdapter(
        child: QuranFindSectionTitle(title: l10n.quranFindQuick),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final word in l10n.quranFindQuickWords.split('|'))
                Material(
                  color: tokens.quranSoft,
                  shape: StadiumBorder(
                    side: BorderSide(color: tokens.borderColor),
                  ),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => _runNow(word),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: 48,
                        minWidth: 72,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.sm,
                        ),
                        child: Center(
                          widthFactor: 1,
                          child: Text(
                            word,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      if (topics != null && topics.isNotEmpty)
        SliverPadding(
          padding: const EdgeInsets.only(top: AppSpacing.xl),
          sliver: SliverToBoxAdapter(
            child: QuranTopicSection(
              ayahs: topics,
              selection: QuranRangeSelection(surah: _filter.surah),
              onOpen: (range) {
                _searchFocus.unfocus();
                openQuranRange(context, range);
              },
            ),
          ),
        ),
    ];
  }

  // -------------------------------------------------------------------------
  // Results

  /// The translations the words are looked for in, and their state.
  _Sources _sources() {
    final id = _filter.translationId;
    if (id != null) {
      if (QuranTranslationInfo.byId(id) != null) {
        final state = ref.watch(quranTranslationProvider(id));
        return _Sources(
          list: [?state.value],
          loading: state.isLoading,
          failed: state.hasError,
          retry: () => ref.invalidate(quranTranslationProvider(id)),
        );
      }
      final downloads = ref.watch(quranDownloadsProvider).value ?? const {};
      if (QuranDownloadItem.byId(id) == null ||
          downloads[id] is! QuranDownloaded) {
        return const _Sources(missing: true);
      }
      final state = ref.watch(quranDownloadedTextProvider(id));
      return _Sources(
        list: [?state.value],
        loading: state.isLoading,
        failed: state.hasError,
        retry: () => ref.invalidate(quranDownloadedTextProvider(id)),
      );
    }
    final shown = ref.watch(quranShownTranslationsProvider);
    if (shown.isNotEmpty) return _Sources(list: shown);
    final fallbackId = quranDefaultTranslationIds.first;
    final state = ref.watch(quranTranslationProvider(fallbackId));
    return _Sources(
      list: [?state.value],
      loading: state.isLoading,
      failed: state.hasError,
      retry: () => ref.invalidate(quranTranslationProvider(fallbackId)),
    );
  }

  QuranSearchResult _result(QuranData data) {
    final span = quranFindSpan(data, _filter);
    final key = '$_query|${span?.first}|${span?.last}|${_filter.exact}';
    if (key != _resultKey) {
      _resultKey = key;
      _resultCache = _search!.search(
        _query,
        first: span?.first,
        last: span?.last,
        exact: _filter.exact,
      );
    }
    return _resultCache!;
  }

  QuranMeaningResult _meaning(QuranData data, List<QuranTranslation> sources) {
    if (sources.isEmpty || _arabic.hasMatch(_query)) {
      return const QuranMeaningResult();
    }
    final span = quranFindSpan(data, _filter);
    final key =
        '$_query|${span?.first}|${span?.last}|${_filter.exact}|'
        '${sources.map((t) => t.info.id).join(',')}';
    if (key != _meaningKey) {
      _meaningKey = key;
      _meaningCache = _meaningSearch.search(
        _query,
        sources,
        first: span?.first,
        last: span?.last,
        exact: _filter.exact,
      );
    }
    return _meaningCache!;
  }

  List<Widget> _resultSlivers(BuildContext context, QuranData data) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final result = _result(data);
    final sources = _sources();
    final meaning = _meaning(data, sources.list);
    final prefs =
        ref.watch(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
    final look = QuranTextLook(
      font: prefs.effectiveFont,
      fontSize: 24,
      lineHeight: 1.9,
    );
    final collectId = widget.collectId;
    final bookmarks = collectId == null
        ? {
            for (final b in ref.watch(quranBookmarksProvider).value ?? const [])
              b.ref,
          }
        : {
            for (final c
                in ref.watch(quranCollectionsProvider).value ?? const [])
              if (c.id == collectId) ...[for (final i in c.items) i.ref],
          };
    final words = QuranMeaningSearch.queryWords(_query);
    final several = sources.list.length > 1;
    final locale = Localizations.localeOf(context).languageCode;

    // Surah names: only the filter's surah, or surahs in the filter's para.
    final surahs = [
      for (final s in result.surahs)
        if ((_filter.surah == null || s.number == _filter.surah) &&
            (_filter.juz == null ||
                quranSurahInJuz(data, s.number, _filter.juz!)))
          s,
    ];
    final at = result.ref;
    final range = result.range;
    final hasDirect =
        at != null ||
        range != null ||
        result.page != null ||
        result.juz != null;
    final arabicSearch = _arabic.hasMatch(_query);
    final nothing =
        !hasDirect &&
        surahs.isEmpty &&
        result.ayahIndexes.isEmpty &&
        meaning.total == 0;

    String countLabel(int shown, int total) => total > shown
        ? l10n.quranFindCountOf(context.qn(shown), context.qn(total))
        : l10n.quranFindCount(context.qn(total));

    Widget card(int index, {QuranTranslation? translation}) {
      final ayah = data.refAt(index);
      final source =
          translation ?? (sources.list.isEmpty ? null : sources.list.first);
      final marked = bookmarks.contains(ayah);
      return QuranAyahResultCard(
        ref: ayah,
        arabic: data.textAt(index),
        look: look,
        translation: source?.textAt(index) ?? '',
        words: translation == null ? const [] : words,
        exact: _filter.exact,
        translator: several && source != null ? source.info.name(locale) : null,
        translationLocale: source == null
            ? null
            : Locale(source.info.languageCode),
        bookmarked: marked,
        collecting: collectId != null,
        onOpen: () => _open(ayah),
        onBookmark: () => _toggleBookmark(ayah, marked),
      );
    }

    Widget? state;
    if (!arabicSearch && sources.missing) {
      state = QuranStateCard(
        icon: Icons.download_for_offline_outlined,
        title: quranTranslatorName(context, _filter.translationId!),
        body: l10n.quranFindMissingTranslation,
        actionLabel: l10n.quranFindOpenDownloads,
        onAction: () => openQuranDownloads(context),
      );
    } else if (!arabicSearch && sources.failed) {
      state = QuranStateCard(
        icon: Icons.error_outline_rounded,
        title: l10n.quranFindError,
        actionLabel: l10n.quranFindRetry,
        onAction: sources.retry,
      );
    } else if (!arabicSearch && sources.loading) {
      state = Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              l10n.quranFindLoading,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
            ),
          ),
        ],
      );
    } else if (nothing) {
      state = QuranStateCard(
        icon: Icons.search_off_rounded,
        title: l10n.quranFindNoResults,
        body: l10n.quranFindNoResultsBody,
        actionLabel: _filter.isDefault ? null : l10n.quranFindRemoveFilters,
        onAction: _filter.isDefault
            ? null
            : () => _setFilter(QuranFindFilter.none),
        primary: false,
      );
    }

    return [
      if (hasDirect) ...[
        SliverToBoxAdapter(
          child: QuranFindSectionTitle(title: l10n.quranFindDirect),
        ),
        if (at != null)
          _padded(
            _JumpCard(
              title: context.surahAyahLabel(at),
              subtitle: l10n.quranJuzPage(
                context.qn(data.juzAt(data.indexOf(at))),
                context.qn(data.pageAt(data.indexOf(at))),
              ),
              arabic: data.text(at),
              look: look,
              onRead: () => _open(at),
              onStory: () {
                _searchFocus.unfocus();
                _remember();
                openQuranStory(
                  context,
                  quranSurahRange(data, at.surah),
                  start: at,
                );
              },
            ),
          ),
        if (range != null)
          _padded(
            _JumpCard(
              title: context.rangeLabel(range),
              subtitle: l10n.quranJuzPage(
                context.qn(data.juzAt(data.indexOf(range.start))),
                context.qn(data.pageAt(data.indexOf(range.start))),
              ),
              arabic: data.text(range.start),
              look: look,
              onRead: () {
                _searchFocus.unfocus();
                _remember();
                openQuranRange(context, range);
              },
              onStory: () {
                _searchFocus.unfocus();
                _remember();
                openQuranStory(context, range);
              },
            ),
          ),
        if (result.page != null)
          SliverToBoxAdapter(
            child: QuranPageTile(
              page: result.page!,
              data: data,
              onTap: () {
                _searchFocus.unfocus();
                _remember();
                openQuranPages(context, result.page!);
              },
            ),
          ),
        if (result.juz != null)
          SliverToBoxAdapter(
            child: QuranJuzTile(
              juz: result.juz!,
              data: data,
              onTap: () => _open(data.juzStart(result.juz!), highlight: false),
            ),
          ),
      ],
      if (surahs.isNotEmpty) ...[
        SliverToBoxAdapter(
          child: QuranFindSectionTitle(
            title: l10n.quranFindSurahMatches,
            count: l10n.quranFindCount(context.qn(surahs.length)),
          ),
        ),
        SliverList.builder(
          itemCount: surahs.length,
          itemBuilder: (context, i) => QuranSurahTile(
            surah: surahs[i],
            onTap: () {
              _searchFocus.unfocus();
              _remember();
              openQuranAt(context, ref, QuranRef(surahs[i].number, 1));
            },
          ),
        ),
      ],
      if (result.ayahTotal > 0) ...[
        SliverToBoxAdapter(
          child: QuranFindSectionTitle(
            title: l10n.quranFindArabicMatches,
            count: countLabel(result.ayahIndexes.length, result.ayahTotal),
          ),
        ),
        SliverList.builder(
          itemCount: result.ayahIndexes.length,
          itemBuilder: (context, i) => card(result.ayahIndexes[i]),
        ),
      ],
      if (meaning.total > 0) ...[
        SliverToBoxAdapter(
          child: QuranFindSectionTitle(
            title: l10n.quranFindTranslationMatches,
            count: countLabel(meaning.hits.length, meaning.total),
          ),
        ),
        SliverList.builder(
          itemCount: meaning.hits.length,
          itemBuilder: (context, i) => card(
            meaning.hits[i].index,
            translation: meaning.hits[i].translation,
          ),
        ),
      ],
      if (state != null) _padded(state, top: AppSpacing.lg),
    ];
  }

  Widget _padded(Widget child, {double top = 0}) => SliverPadding(
    padding: EdgeInsets.fromLTRB(
      context.tokens.pagePadding,
      top,
      context.tokens.pagePadding,
      AppSpacing.md,
    ),
    sliver: SliverToBoxAdapter(child: child),
  );
}

/// The translations a word search reads, and whether they are there yet.
class _Sources {
  const _Sources({
    this.list = const [],
    this.loading = false,
    this.failed = false,
    this.missing = false,
    this.retry,
  });

  final List<QuranTranslation> list;
  final bool loading;
  final bool failed;

  /// The filter names a download that is not on the phone.
  final bool missing;
  final VoidCallback? retry;
}

/// The two search modes, side by side; the picked one tinted with a line
/// under it.
class _ModeTabs extends StatelessWidget {
  const _ModeTabs({
    required this.selected,
    required this.labels,
    required this.onSelect,
  });

  final int selected;
  final List<String> labels;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                selected: i == selected,
                button: true,
                child: Material(
                  color: i == selected
                      ? tokens.quranSoft
                      : tokens.cardBackground,
                  child: InkWell(
                    onTap: () => onSelect(i),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 54),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.sm,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            labels[i],
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: i == selected
                                  ? tokens.textPrimary
                                  : tokens.textSecondary,
                              fontWeight: i == selected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            height: 3,
                            width: i == selected ? 96 : 0,
                            decoration: BoxDecoration(
                              color: tokens.quranAccent,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({
    required this.query,
    required this.onTap,
    required this.onRemove,
  });

  final String query;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
        constraints: const BoxConstraints(minHeight: 56),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: tokens.dividerColor)),
        ),
        child: Row(
          children: [
            Icon(Icons.history_rounded, color: tokens.textSecondary),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                query,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(color: tokens.textPrimary),
              ),
            ),
            IconButton(
              tooltip: l10n.quranFindRemoveRecent(query),
              onPressed: onRemove,
              icon: Icon(Icons.close_rounded, color: tokens.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// An ayah or a range found by its number ("২:২৫৫", "বাকারা ২৫৫-২৫৭"):
/// what it is, its first line of Arabic, and "পড়ুন" / "স্টোরিতে দেখুন".
class _JumpCard extends StatelessWidget {
  const _JumpCard({
    required this.title,
    required this.subtitle,
    required this.arabic,
    required this.look,
    required this.onRead,
    required this.onStory,
  });

  final String title;
  final String subtitle;
  final String arabic;
  final QuranTextLook look;
  final VoidCallback onRead;
  final VoidCallback onStory;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            subtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: tokens.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            look.display(arabic),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textDirection: TextDirection.rtl,
            style: look.style(tokens.textPrimary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: onRead,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: tokens.quranAccent,
                    foregroundColor: tokens.quranOnAccent,
                  ),
                  child: Text(l10n.quranReadIt),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton(
                  onPressed: onStory,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    foregroundColor: tokens.textPrimary,
                    side: BorderSide(color: tokens.borderColor),
                  ),
                  child: Text(l10n.quranSeeInStory),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
