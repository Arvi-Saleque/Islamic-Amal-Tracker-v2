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
import 'widgets/quran_look.dart';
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
            if (_query.isEmpty)
              SliverToBoxAdapter(child: _Examples(onPick: _fill))
            else if (data != null)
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
            onStory: () => openQuranStory(
              context,
              quranSurahRange(data, ref.surah),
              start: ref,
            ),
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
            onRead: () => openQuranRange(context, range),
            onStory: () => openQuranStory(context, range),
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
              onTap: () => openQuranPages(context, result.page!),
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
  const _Examples({required this.onPick});

  final ValueChanged<String> onPick;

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
