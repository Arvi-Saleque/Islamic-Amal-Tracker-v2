import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/chips/premium_segmented_control.dart';
import '../../../shared/widgets/feedback/premium_error_card.dart';
import '../../../shared/widgets/feedback/premium_loading_card.dart';
import '../../../shared/widgets/navigation/premium_bottom_nav_bar.dart';
import '../data/quran_reader_store.dart';
import '../data/quran_repository.dart';
import '../domain/quran_models.dart';
import 'quran_acknowledgements_screen.dart';
import 'quran_l10n.dart';
import 'quran_navigation.dart';
import 'quran_page_screen.dart';
import 'quran_search_screen.dart';
import 'widgets/quran_bookmark_list.dart';
import 'widgets/quran_daily_surahs.dart';
import 'widgets/quran_hero_card.dart';
import 'widgets/quran_index_tiles.dart';
import 'widgets/quran_sheets.dart';

enum _QuranIndex { surahs, juz, pages, bookmarks }

/// The Quran's own page: where the user stopped, the daily surahs, and
/// the surah / juz / page / bookmark lists. Search opens its own screen.
/// Shown by [QuranHomeScreen].
class QuranTab extends ConsumerStatefulWidget {
  const QuranTab({super.key});

  @override
  ConsumerState<QuranTab> createState() => _QuranTabState();
}

class _QuranTabState extends ConsumerState<QuranTab> {
  _QuranIndex _index = _QuranIndex.surahs;

  void _open(QuranRef ref, {bool highlight = false}) =>
      openQuranReader(context, ref, highlight: highlight);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final dataAsync = ref.watch(quranDataProvider);
    final data = dataAsync.value;
    final lastRead = ref.watch(quranLastReadProvider).value;
    final lastIndex = data == null || lastRead == null
        ? null
        : data.indexOf(data.clamp(lastRead.ref));

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: _Header(dataReady: data != null)),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            tokens.pagePadding,
            AppSpacing.lg,
            tokens.pagePadding,
            AppSpacing.lg,
          ),
          sliver: const SliverToBoxAdapter(child: QuranHeroCard()),
        ),
        const SliverToBoxAdapter(child: QuranDailySurahs()),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            tokens.pagePadding,
            AppSpacing.lg,
            tokens.pagePadding,
            AppSpacing.sm,
          ),
          sliver: SliverToBoxAdapter(
            child: PremiumSegmentedControl<_QuranIndex>(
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
                  value: _QuranIndex.pages,
                  label: l10n.quranPagesTab,
                ),
                PremiumSegmentedOption(
                  value: _QuranIndex.bookmarks,
                  label: l10n.quranBookmarksTab,
                ),
              ],
              onChanged: (v) => setState(() => _index = v),
            ),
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
        else
          switch (_index) {
            _QuranIndex.surahs => SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) => QuranSurahTile(
                  surah: data.surahs[i],
                  readingNow: lastRead?.ref.surah == i + 1,
                  onTap: () => _open(QuranRef(i + 1, 1)),
                ),
                childCount: data.surahs.length,
              ),
            ),
            _QuranIndex.juz => SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) => QuranJuzTile(
                  juz: i + 1,
                  data: data,
                  readingNow:
                      lastIndex != null && data.juzAt(lastIndex) == i + 1,
                  onTap: () => _open(data.juzStart(i + 1)),
                ),
                childCount: QuranData.juzCount,
              ),
            ),
            _QuranIndex.pages => SliverList(
              delegate: SliverChildBuilderDelegate((context, i) {
                if (i == 0) {
                  return Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: tokens.pagePadding,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton.icon(
                        onPressed: () async {
                          final page = await showQuranGoToPageDialog(context);
                          if (page != null && context.mounted) {
                            openQuranPages(context, page);
                          }
                        },
                        icon: const Icon(Icons.find_in_page_outlined),
                        label: Text(l10n.quranGoToPage),
                      ),
                    ),
                  );
                }
                return QuranPageTile(
                  page: i,
                  data: data,
                  readingNow: lastIndex != null && data.pageAt(lastIndex) == i,
                  onTap: () => openQuranPages(context, i),
                );
              }, childCount: data.pages + 1),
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
            padding: EdgeInsets.fromLTRB(
              tokens.pagePadding,
              AppSpacing.md,
              tokens.pagePadding,
              0,
            ),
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
}

/// "আল-কুরআন", the counts under it, and the search and settings buttons.
class _Header extends StatelessWidget {
  const _Header({required this.dataReady});

  final bool dataReady;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final canPop = Navigator.of(context).canPop();
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        canPop ? AppSpacing.xs : tokens.pagePadding,
        AppSpacing.md,
        tokens.pagePadding,
        0,
      ),
      child: Row(
        children: [
          if (canPop)
            IconButton(
              tooltip: l10n.quranBack,
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const BackButtonIcon(),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.quranHomeTitle,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  l10n.quranHomeStats(
                    context.qn(QuranData.surahCount),
                    context.qn(QuranData.juzCount),
                    context.qn(604),
                  ),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          _HeaderButton(
            tooltip: l10n.quranSearch,
            onPressed: dataReady ? () => openQuranSearch(context) : null,
            child: Icon(Icons.search_rounded, color: tokens.textPrimary),
          ),
          const SizedBox(width: AppSpacing.sm),
          _HeaderButton(
            tooltip: l10n.quranReaderSettings,
            onPressed: () => showQuranReaderSettings(context),
            child: Text(
              'Aa',
              style: theme.textTheme.titleMedium?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({
    required this.tooltip,
    required this.onPressed,
    required this.child,
  });

  final String tooltip;
  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: tokens.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: tokens.borderColor),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onPressed,
          child: SizedBox.square(
            dimension: 48,
            child: Semantics(
              button: true,
              label: tooltip,
              child: Center(child: ExcludeSemantics(child: child)),
            ),
          ),
        ),
      ),
    );
  }
}
