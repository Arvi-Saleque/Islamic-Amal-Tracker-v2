import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/inputs/premium_search_field.dart';
import '../data/quran_fonts.dart';
import '../data/quran_reader_store.dart';
import '../data/quran_repository.dart';
import '../data/quran_topics_provider.dart';
import '../domain/quran_models.dart';
import '../data/quran_translation_repository.dart';
import '../domain/quran_meaning_search.dart';
import '../domain/quran_search.dart';
import '../domain/quran_translation.dart';
import 'quran_l10n.dart';
import 'quran_navigation.dart';
import 'quran_open.dart';
import 'quran_page_screen.dart';
import 'quran_story_screen.dart';
import 'widgets/quran_ayah_view.dart';
import 'widgets/quran_index_tiles.dart';
import 'widgets/quran_look.dart';
import 'widgets/quran_range_picker.dart';
import 'widgets/quran_topic_section.dart';
import 'widgets/quran_state_views.dart';

/// Opens the Quran search over the whole app.
Future<void> openQuranSearch(BuildContext context) => Navigator.of(
  context,
  rootNavigator: true,
).push(MaterialPageRoute<void>(builder: (_) => const QuranSearchScreen()));

/// Search by surah name, ayah ("২:২৫৫"), range, page, juz or an Arabic
/// word. An ayah or a range comes first as a card that opens it in the
/// reader or in story mode.
class QuranSearchScreen extends ConsumerStatefulWidget {
  const QuranSearchScreen({super.key});

  @override
  ConsumerState<QuranSearchScreen> createState() => _QuranSearchScreenState();
}

class _QuranSearchScreenState extends ConsumerState<QuranSearchScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  String _query = '';
  QuranSearch? _search;
  final _meaningSearch = QuranMeaningSearch();
  String? _meaningKey;
  QuranMeaningResult? _meaningCache;
  QuranRangeSelection _selection = const QuranRangeSelection();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 300), () {
        if (mounted) setState(() => _query = _searchController.text.trim());
      });
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  /// Keeps the query among the recent searches once a result is opened.
  void _remember() {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;
    ref.read(quranReaderStoreProvider).addRecentSearch(query);
  }

  void _open(QuranRef at, {bool highlight = false}) {
    _remember();
    openQuranReader(context, at, highlight: highlight);
  }

  /// Keeps the picked surah and ayahs among the recent searches.
  void _rememberSelection(QuranData data) {
    final query = _selection.query(context, data);
    if (query.isEmpty) return;
    ref.read(quranReaderStoreProvider).addRecentSearch(query);
  }

  void _readSelection(QuranData data, QuranRange range) {
    _rememberSelection(data);
    if (_selection.hasAyahs) {
      openQuranRange(context, range);
    } else {
      openQuranAt(context, ref, range.start);
    }
  }

  void _storySelection(QuranData data, QuranRange range) {
    _rememberSelection(data);
    openQuranStory(context, range, start: range.start);
  }

  void _fill(String text) {
    _searchController.text = text;
    _searchController.selection = TextSelection.collapsed(offset: text.length);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final data = ref.watch(quranDataProvider).value;
    if (data != null && _search?.data != data) _search = QuranSearch(data);
    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: SafeArea(
        child: Column(
          children: [
            // The search field stays at the top while the page scrolls.
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSpacing.xs,
                AppSpacing.sm,
                tokens.pagePadding,
                AppSpacing.md,
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: l10n.quranBack,
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const BackButtonIcon(),
                  ),
                  Expanded(
                    child: PremiumSearchField(
                      controller: _searchController,
                      hintText: l10n.quranSearchHint,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  if (_query.isEmpty && data != null) ...[
                    SliverPadding(
                      padding: EdgeInsets.symmetric(
                        horizontal: tokens.pagePadding,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: QuranRangePickerCard(
                          data: data,
                          selection: _selection,
                          onChanged: (s) => setState(() => _selection = s),
                          onRead: (range) => _readSelection(data, range),
                          onStory: (range) => _storySelection(data, range),
                        ),
                      ),
                    ),
                    if (ref.watch(quranTopicAyahsProvider) case final topics?
                        when topics.isNotEmpty)
                      SliverPadding(
                        padding: const EdgeInsets.only(top: AppSpacing.lg),
                        sliver: SliverToBoxAdapter(
                          child: QuranTopicSection(
                            ayahs: topics,
                            selection: _selection,
                            onOpen: (range) => openQuranRange(context, range),
                          ),
                        ),
                      ),
                  ],
                  if (_query.isEmpty)
                    SliverToBoxAdapter(
                      child: _Examples(
                        onPick: _fill,
                        recent:
                            ref.watch(quranRecentSearchesProvider).value ??
                            const [],
                        onClearRecent: () => ref
                            .read(quranReaderStoreProvider)
                            .clearRecentSearches(),
                      ),
                    )
                  else if (data != null)
                    ..._searchResults(context, data, _search!.search(_query)),
                  if (_query.isNotEmpty && data != null)
                    ..._meaningResults(context, data),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: AppSpacing.xl),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _searchResults(
    BuildContext context,
    QuranData data,
    QuranSearchResult result,
  ) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    if (result.isEmpty && _meaning(result).total == 0) {
      return [
        SliverPadding(
          padding: EdgeInsets.all(tokens.pagePadding),
          sliver: SliverToBoxAdapter(
            child: QuranStateCard(
              icon: Icons.search_off_rounded,
              title: l10n.quranNoResults,
              body: l10n.quranSearchHint,
            ),
          ),
        ),
      ];
    }

    final ref = result.ref;
    final range = result.range;
    final hasMore =
        result.page != null || result.juz != null || result.surahs.isNotEmpty;

    return [
      if (ref != null)
        _cardSliver(
          _JumpCard(
            label: l10n.quranSearchGoTo,
            title: context.surahAyahLabel(ref),
            subtitle: l10n.quranJuzPage(
              context.qn(data.juzAt(data.indexOf(ref))),
              context.qn(data.pageAt(data.indexOf(ref))),
            ),
            arabic: data.text(ref),
            onRead: () => _open(ref, highlight: true),
            onStory: () {
              _remember();
              openQuranStory(
                context,
                quranSurahRange(data, ref.surah),
                start: ref,
              );
            },
          ),
        ),
      if (range != null)
        _cardSliver(
          _JumpCard(
            label: l10n.quranSearchReadPart,
            title: context.rangeLabel(range),
            subtitle: l10n.quranJuzPage(
              context.qn(data.juzAt(data.indexOf(range.start))),
              context.qn(data.pageAt(data.indexOf(range.start))),
            ),
            arabic: data.text(range.start),
            onRead: () {
              _remember();
              openQuranRange(context, range);
            },
            onStory: () {
              _remember();
              openQuranStory(context, range);
            },
          ),
        ),
      if (hasMore)
        SliverToBoxAdapter(child: _SectionTitle(l10n.quranMoreMatches)),
      SliverList(
        delegate: SliverChildListDelegate([
          if (result.page != null)
            QuranPageTile(
              page: result.page!,
              data: data,
              onTap: () {
                _remember();
                openQuranPages(context, result.page!);
              },
            ),
          if (result.juz != null)
            QuranJuzTile(
              juz: result.juz!,
              data: data,
              onTap: () => _open(data.juzStart(result.juz!)),
            ),
          for (final s in result.surahs)
            QuranSurahTile(surah: s, onTap: () => _open(QuranRef(s.number, 1))),
        ]),
      ),
      if (result.ayahTotal > 0)
        SliverToBoxAdapter(
          child: _SectionTitle(
            [
              l10n.quranSearchAyahs(context.qn(result.ayahTotal)),
              if (result.ayahTotal > result.ayahIndexes.length)
                l10n.quranSearchShowingFirst(
                  context.qn(result.ayahIndexes.length),
                ),
            ].join(' '),
          ),
        ),
      SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, i) => _AyahResultTile(
            data: data,
            index: result.ayahIndexes[i],
            onTap: () =>
                _open(data.refAt(result.ayahIndexes[i]), highlight: true),
          ),
          childCount: result.ayahIndexes.length,
        ),
      ),
    ];
  }

  /// The translations searched by meaning: the ones the reader shows,
  /// else the default one.
  List<QuranTranslation> _meaningSources() {
    final shown = ref.watch(quranShownTranslationsProvider);
    if (shown.isNotEmpty) return shown;
    final fallback = ref
        .watch(quranTranslationProvider(quranDefaultTranslationIds.first))
        .value;
    return [?fallback];
  }

  /// A search of the translations, for a query that is not a reference,
  /// a page, a juz or Arabic.
  QuranMeaningResult _meaning(QuranSearchResult result) {
    if (result.ref != null ||
        result.range != null ||
        result.page != null ||
        result.juz != null ||
        result.ayahTotal > 0 ||
        RegExp('[\u0600-\u06FF]').hasMatch(_query)) {
      return const QuranMeaningResult();
    }
    final sources = _meaningSources();
    final key = '$_query|${sources.map((t) => t.info.id).join(',')}';
    if (key != _meaningKey) {
      _meaningKey = key;
      _meaningCache = _meaningSearch.search(_query, sources);
    }
    return _meaningCache!;
  }

  List<Widget> _meaningResults(BuildContext context, QuranData data) {
    final l10n = AppLocalizations.of(context);
    final result = _meaning(_search!.search(_query));
    if (result.total == 0) return const [];
    final words = QuranMeaningSearch.queryWords(_query);
    final several = _meaningSources().length > 1;
    return [
      SliverToBoxAdapter(
        child: _SectionTitle(
          [
            l10n.quranSearchMeaning(context.qn(result.total)),
            if (result.total > result.hits.length)
              l10n.quranSearchShowingFirst(context.qn(result.hits.length)),
          ].join(' '),
        ),
      ),
      SliverList(
        delegate: SliverChildBuilderDelegate((context, i) {
          final hit = result.hits[i];
          return _MeaningResultTile(
            data: data,
            hit: hit,
            words: words,
            showTranslator: several,
            onTap: () => _open(data.refAt(hit.index), highlight: true),
          );
        }, childCount: result.hits.length),
      ),
    ];
  }

  Widget _cardSliver(Widget child) => SliverPadding(
    padding: EdgeInsets.fromLTRB(
      context.tokens.pagePadding,
      0,
      context.tokens.pagePadding,
      AppSpacing.md,
    ),
    sliver: SliverToBoxAdapter(child: child),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        tokens.pagePadding,
        AppSpacing.md,
        tokens.pagePadding,
        AppSpacing.xs,
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: tokens.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// An ayah or a range found by its number: what it is, its first line of
/// Arabic, and "পড়ুন" / "স্টোরিতে দেখুন".
class _JumpCard extends StatelessWidget {
  const _JumpCard({
    required this.label,
    required this.title,
    required this.subtitle,
    required this.arabic,
    required this.onRead,
    required this.onStory,
  });

  final String label;
  final String title;
  final String subtitle;
  final String arabic;
  final VoidCallback onRead;
  final VoidCallback onStory;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final look = QuranTextLook(
      font: QuranFont.defaultFont,
      fontSize: 20,
      lineHeight: 1.9,
    );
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
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: tokens.readableOn(
                tokens.quranAccent,
                tokens.cardBackground,
              ),
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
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

/// Before anything is typed: kinds of search to try, as chips.
class _Examples extends StatelessWidget {
  const _Examples({
    required this.onPick,
    this.recent = const [],
    this.onClearRecent,
  });

  final ValueChanged<String> onPick;

  /// Searches whose result was opened, newest first.
  final List<String> recent;
  final VoidCallback? onClearRecent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(l10n.quranSearchTryThese),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final example in l10n.quranSearchExamples.split('|'))
                ActionChip(
                  label: Text(example),
                  onPressed: () => onPick(example),
                  backgroundColor: tokens.cardBackground,
                  side: BorderSide(color: tokens.borderColor),
                  shape: const StadiumBorder(),
                ),
            ],
          ),
        ),
        if (recent.isNotEmpty) ...[
          Padding(
            padding: EdgeInsetsDirectional.only(end: tokens.pagePadding),
            child: Row(
              children: [
                Expanded(child: _SectionTitle(l10n.quranRecentSearches)),
                if (onClearRecent != null)
                  TextButton(
                    onPressed: onClearRecent,
                    style: TextButton.styleFrom(
                      foregroundColor: tokens.textSecondary,
                      minimumSize: const Size(48, 48),
                    ),
                    child: Text(l10n.quranRecentSearchesClear),
                  ),
              ],
            ),
          ),
          for (final query in recent)
            ListTile(
              contentPadding: EdgeInsets.symmetric(
                horizontal: tokens.pagePadding,
              ),
              leading: Icon(Icons.history_rounded, color: tokens.textSecondary),
              title: Text(query),
              onTap: () => onPick(query),
            ),
        ],
      ],
    );
  }
}

class _AyahResultTile extends ConsumerWidget {
  const _AyahResultTile({
    required this.data,
    required this.index,
    required this.onTap,
  });

  final QuranData data;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final look = QuranTextLook(
      font: QuranFont.defaultFont,
      fontSize: 22,
      lineHeight: 1.9,
    );
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: tokens.pagePadding,
          vertical: AppSpacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.surahAyahLabel(data.refAt(index)),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: tokens.dua,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              look.display(data.textAt(index)),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textDirection: TextDirection.rtl,
              style: look.style(tokens.textPrimary),
            ),
            Divider(color: tokens.dividerColor, height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

/// An ayah found by its translation: the reference and a few words of the
/// translation around the match, the match in bold.
class _MeaningResultTile extends StatelessWidget {
  const _MeaningResultTile({
    required this.data,
    required this.hit,
    required this.words,
    required this.showTranslator,
    required this.onTap,
  });

  final QuranData data;
  final QuranMeaningHit hit;
  final List<String> words;
  final bool showTranslator;
  final VoidCallback onTap;

  static const _before = 50;
  static const _after = 110;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final text = hit.translation.textAt(hit.index);
    final match = QuranMeaningSearch.firstMatch(text, words);
    final plain = match?.plain ?? text.replaceAll(RegExp('<[^>]*>'), '').trim();
    final spans = <TextSpan>[];
    if (match == null) {
      spans.add(TextSpan(text: plain));
    } else {
      final from = (match.start - _before).clamp(0, plain.length);
      final to = (match.end + _after).clamp(0, plain.length);
      spans
        ..add(
          TextSpan(
            text:
                '${from > 0 ? '… ' : ''}${plain.substring(from, match.start)}',
          ),
        )
        ..add(
          TextSpan(
            text: plain.substring(match.start, match.end),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: tokens.quranInk,
            ),
          ),
        )
        ..add(
          TextSpan(
            text:
                '${plain.substring(match.end, to)}${to < plain.length ? ' …' : ''}',
          ),
        );
    }
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: tokens.pagePadding,
          vertical: AppSpacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.surahAyahLabel(data.refAt(hit.index)),
              style: theme.textTheme.labelLarge?.copyWith(
                color: tokens.dua,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text.rich(
              TextSpan(children: spans),
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              locale: Locale(hit.translation.info.languageCode),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tokens.textPrimary,
                height: 1.6,
              ),
            ),
            if (showTranslator)
              Text(
                hit.translation.info.name(locale),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
            Divider(color: tokens.dividerColor, height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}
