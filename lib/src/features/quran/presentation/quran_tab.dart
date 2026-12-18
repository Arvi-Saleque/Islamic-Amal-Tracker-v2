import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/chips/premium_segmented_control.dart';
import '../../../shared/widgets/feedback/premium_error_card.dart';
import '../../../shared/widgets/feedback/premium_loading_card.dart';
import '../../../shared/widgets/inputs/premium_search_field.dart';
import '../../../shared/widgets/navigation/premium_bottom_nav_bar.dart';
import '../data/quran_fonts.dart';
import '../data/quran_repository.dart';
import '../domain/quran_models.dart';
import '../domain/quran_search.dart';
import 'quran_acknowledgements_screen.dart';
import 'quran_l10n.dart';
import 'quran_navigation.dart';
import 'quran_page_screen.dart';
import 'quran_story_screen.dart';
import 'widgets/quran_ayah_view.dart';
import 'widgets/quran_bookmark_list.dart';
import 'widgets/quran_continue_card.dart';
import 'widgets/quran_sheets.dart';

enum _QuranIndex { surahs, juz, bookmarks }

/// The Quran's index: continue reading, search, and the surah / juz /
/// bookmark lists. Shown by [QuranHomeScreen].
class QuranTab extends ConsumerStatefulWidget {
  const QuranTab({super.key});

  @override
  ConsumerState<QuranTab> createState() => _QuranTabState();
}

class _QuranTabState extends ConsumerState<QuranTab> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  String _query = '';
  _QuranIndex _index = _QuranIndex.surahs;
  QuranSearch? _search;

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

  void _open(QuranRef ref, {bool highlight = false}) =>
      openQuranReader(context, ref, highlight: highlight);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final dataAsync = ref.watch(quranDataProvider);
    final data = dataAsync.value;
    if (data != null && _search?.data != data) _search = QuranSearch(data);

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            tokens.pagePadding,
            AppSpacing.md,
            tokens.pagePadding,
            AppSpacing.md,
          ),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              const QuranContinueCard(),
              const SizedBox(height: AppSpacing.md),
              PremiumSearchField(
                controller: _searchController,
                hintText: l10n.quranSearchHint,
              ),
              if (_query.isEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                PremiumSegmentedControl<_QuranIndex>(
                  value: _index,
                  accent: tokens.dua,
                  options: [
                    PremiumSegmentedOption(
                      value: _QuranIndex.surahs,
                      label: l10n.quranSurahsTab,
                    ),
                    PremiumSegmentedOption(
                      value: _QuranIndex.juz,
                      label: l10n.quranJuzTab,
                    ),
                    PremiumSegmentedOption(
                      value: _QuranIndex.bookmarks,
                      label: l10n.quranBookmarksTab,
                    ),
                  ],
                  onChanged: (v) => setState(() => _index = v),
                ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: data == null
                        ? null
                        : () async {
                            final page = await showQuranGoToPageDialog(context);
                            if (page != null && context.mounted) {
                              openQuranPages(context, page);
                            }
                          },
                    icon: const Icon(Icons.find_in_page_outlined),
                    label: Text(l10n.quranGoToPage),
                  ),
                ),
              ],
            ]),
          ),
        ),
        if (dataAsync.isLoading && data == null)
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
            sliver: SliverToBoxAdapter(
              child: PremiumLoadingCard(accentColor: tokens.dua),
            ),
          )
        else if (data == null)
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
            sliver: SliverToBoxAdapter(
              child: Column(
                children: [
                  PremiumErrorCard(message: l10n.quranLoadError),
                  TextButton(
                    onPressed: () => ref.invalidate(quranDataProvider),
                    child: Text(l10n.quranTryAgain),
                  ),
                ],
              ),
            ),
          )
        else if (_query.isNotEmpty)
          ..._searchResults(context, data, _search!.search(_query))
        else
          switch (_index) {
            _QuranIndex.surahs => SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) => _SurahTile(
                  surah: data.surahs[i],
                  onTap: () => _open(QuranRef(i + 1, 1)),
                ),
                childCount: data.surahs.length,
              ),
            ),
            _QuranIndex.juz => SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) => _JuzTile(
                  juz: i + 1,
                  data: data,
                  onTap: () => _open(data.juzStart(i + 1)),
                ),
                childCount: QuranData.juzCount,
              ),
            ),
            _QuranIndex.bookmarks => SliverToBoxAdapter(
              child: QuranBookmarkList(
                shrinkWrap: true,
                onOpen: (ref) => _open(ref, highlight: true),
              ),
            ),
          },
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.favorite_outline_rounded,
                color: tokens.textSecondary,
              ),
              title: Text(l10n.quranAcknowledgements),
              subtitle: Text(l10n.quranAcknowledgementsSubtitle),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute<void>(
                  builder: (_) => const QuranAcknowledgementsScreen(),
                ),
              ),
            ),
          ),
        ),
        const SliverToBoxAdapter(
          child: SizedBox(height: kIamBottomNavHeight + kIamFabNavGap + 16),
        ),
      ],
    );
  }

  List<Widget> _searchResults(
    BuildContext context,
    QuranData data,
    QuranSearchResult result,
  ) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    if (result.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              children: [
                Icon(
                  Icons.search_off_rounded,
                  size: 40,
                  color: tokens.textMuted,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.quranNoResults,
                  style: TextStyle(color: tokens.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ];
    }

    Widget jump(IconData icon, String title, QuranRef target) => ListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
      leading: Icon(icon, color: tokens.dua),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => _open(target, highlight: true),
    );

    return [
      SliverList(
        delegate: SliverChildListDelegate([
          if (result.ref != null)
            jump(
              Icons.menu_book_rounded,
              l10n.quranSearchOpenAyah(context.surahAyahLabel(result.ref!)),
              result.ref!,
            ),
          if (result.range != null)
            ListTile(
              contentPadding: EdgeInsets.symmetric(
                horizontal: tokens.pagePadding,
              ),
              leading: Icon(Icons.format_list_numbered_rtl, color: tokens.dua),
              title: Text(
                l10n.quranSearchOpenRange(context.rangeLabel(result.range!)),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => openQuranRange(context, result.range!),
            ),
          if (result.range != null)
            ListTile(
              contentPadding: EdgeInsets.symmetric(
                horizontal: tokens.pagePadding,
              ),
              leading: Icon(Icons.view_day_outlined, color: tokens.dua),
              title: Text(
                l10n.quranSearchStoryRange(context.rangeLabel(result.range!)),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => openQuranStory(context, result.range!),
            ),
          if (result.page != null)
            ListTile(
              contentPadding: EdgeInsets.symmetric(
                horizontal: tokens.pagePadding,
              ),
              leading: Icon(Icons.find_in_page_outlined, color: tokens.dua),
              title: Text(l10n.quranPageNumber(context.qn(result.page!))),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => openQuranPages(context, result.page!),
            ),
          if (result.juz != null)
            jump(
              Icons.layers_outlined,
              l10n.quranJuzNumber(context.qn(result.juz!)),
              data.juzStart(result.juz!),
            ),
          for (final s in result.surahs)
            _SurahTile(surah: s, onTap: () => _open(QuranRef(s.number, 1))),
          if (result.ayahTotal > 0)
            Padding(
              padding: EdgeInsets.fromLTRB(
                tokens.pagePadding,
                AppSpacing.md,
                tokens.pagePadding,
                AppSpacing.xs,
              ),
              child: Text(
                [
                  l10n.quranSearchAyahs(context.qn(result.ayahTotal)),
                  if (result.ayahTotal > result.ayahIndexes.length)
                    l10n.quranSearchShowingFirst(
                      context.qn(result.ayahIndexes.length),
                    ),
                ].join(' '),
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(color: tokens.textSecondary),
              ),
            ),
        ]),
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
}

class _SurahTile extends StatelessWidget {
  const _SurahTile({required this.surah, required this.onTap});

  final SurahInfo surah;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: tokens.pagePadding,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: tokens.dua.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Text(
                context.qn(surah.number),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: tokens.dua,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.surahName(surah.number),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    [
                      surah.isMakki ? l10n.quranMakki : l10n.quranMadani,
                      l10n.quranAyahCount(context.qn(surah.ayahCount)),
                    ].join(' · '),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              surah.nameAr,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: 'Hafs',
                fontFamilyFallback: const ['NotoNaskhArabic'],
                fontSize: 22,
                color: tokens.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _JuzTile extends StatelessWidget {
  const _JuzTile({required this.juz, required this.data, required this.onTap});

  final int juz;
  final QuranData data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final start = data.juzStart(juz);
    final page = data.pageAt(data.indexOf(start));
    return ListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
      leading: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: tokens.dua.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Text(
          context.qn(juz),
          style: TextStyle(color: tokens.dua, fontWeight: FontWeight.w700),
        ),
      ),
      title: Text(l10n.quranJuzNumber(context.qn(juz))),
      subtitle: Text(
        [
          l10n.quranJuzStart(
            l10n.quranSurahName(context.surahName(start.surah)),
            context.qn(start.ayah),
          ),
          l10n.quranPageNumber(context.qn(page)),
        ].join(' · '),
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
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
