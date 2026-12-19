import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/inputs/premium_search_field.dart';
import '../data/quran_fonts.dart';
import '../data/quran_repository.dart';
import '../domain/quran_models.dart';
import '../domain/quran_search.dart';
import 'quran_l10n.dart';
import 'quran_navigation.dart';
import 'quran_page_screen.dart';
import 'quran_story_screen.dart';
import 'widgets/quran_ayah_view.dart';
import 'widgets/quran_index_tiles.dart';

/// Opens the Quran search over the whole app.
Future<void> openQuranSearch(BuildContext context) => Navigator.of(
  context,
  rootNavigator: true,
).push(MaterialPageRoute<void>(builder: (_) => const QuranSearchScreen()));

/// Search by surah name, ayah ("২:২৫৫"), range, page, juz or an Arabic
/// word.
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
    final data = ref.watch(quranDataProvider).value;
    if (data != null && _search?.data != data) _search = QuranSearch(data);
    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: SafeArea(
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSpacing.xs,
                AppSpacing.sm,
                tokens.pagePadding,
                AppSpacing.md,
              ),
              sliver: SliverToBoxAdapter(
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
            ),
            if (data != null && _query.isNotEmpty)
              ..._searchResults(context, data, _search!.search(_query)),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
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
            QuranSurahTile(surah: s, onTap: () => _open(QuranRef(s.number, 1))),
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
