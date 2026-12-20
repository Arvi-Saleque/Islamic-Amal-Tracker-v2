import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../data/quran_repository.dart';
import '../../domain/quran_models.dart';
import '../../domain/quran_search.dart';
import '../quran_l10n.dart';
import 'quran_look.dart';
import 'quran_star_badge.dart';

/// What [showQuranSurahPicker] gives back for "সব সূরা".
const quranAllSurahsPick = 0;

/// The surah list as a sheet ("সূরা বাছুন"): a search field (Bangla,
/// English or Arabic name, either digits) and the 114 surahs, the
/// [selected] one tinted with a tick. A tap picks and closes. With
/// [allowAll] the list starts with "সব সূরা", returned as
/// [quranAllSurahsPick]. Null when closed without a pick.
Future<int?> showQuranSurahPicker(
  BuildContext context, {
  int? selected,
  bool allowAll = false,
}) {
  return showAppBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: context.tokens.pageBackground,
    builder: (_) =>
        QuranSurahPickerSheet(selected: selected, allowAll: allowAll),
  );
}

class QuranSurahPickerSheet extends ConsumerStatefulWidget {
  const QuranSurahPickerSheet({
    this.selected,
    this.allowAll = false,
    super.key,
  });

  final int? selected;
  final bool allowAll;

  @override
  ConsumerState<QuranSurahPickerSheet> createState() =>
      _QuranSurahPickerSheetState();
}

class _QuranSurahPickerSheetState extends ConsumerState<QuranSurahPickerSheet> {
  final _query = TextEditingController();
  ScrollController? _scroll;
  QuranSearch? _search;

  static const _rowHeight = 76.0;

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _query.dispose();
    _scroll?.dispose();
    super.dispose();
  }

  /// Starts with the picked surah in view (a few rows from the top).
  ScrollController _controller(double rowExtent) {
    final existing = _scroll;
    if (existing != null) return existing;
    final selected = widget.selected;
    var offset = 0.0;
    if (selected != null && selected > 0) {
      final row = selected - 1 + (widget.allowAll ? 1 : 0);
      offset = ((row - 2) * rowExtent).clamp(0, double.infinity);
    }
    return _scroll = ScrollController(initialScrollOffset: offset);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final data = ref.watch(quranDataProvider).value;
    if (data != null && _search?.data != data) _search = QuranSearch(data);
    final typing = _query.text.trim().isNotEmpty;
    final surahs = _search?.surahsMatching(_query.text) ?? const <SurahInfo>[];
    final showAll = widget.allowAll && !typing;
    final media = MediaQuery.of(context);
    final rowExtent = _rowHeight * media.textScaler.scale(1).clamp(1.0, 1.8);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: tokens.borderColor),
    );

    return SizedBox(
      height: media.size.height * 0.88,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              tokens.pagePadding,
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.quranFindPickSurah,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close_rounded, color: tokens.textPrimary),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
            child: TextField(
              controller: _query,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.quranFindPickerHint,
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: tokens.readableOn(
                    tokens.quranAccent,
                    tokens.cardBackground,
                  ),
                ),
                suffixIcon: typing
                    ? IconButton(
                        tooltip: l10n.quranFindClear,
                        onPressed: _query.clear,
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
                filled: true,
                fillColor: tokens.cardBackground,
                border: border,
                enabledBorder: border,
                focusedBorder: border.copyWith(
                  borderSide: BorderSide(color: tokens.quranAccent, width: 1.4),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: data == null
                ? const Center(child: CircularProgressIndicator())
                : surahs.isEmpty && !showAll
                ? Padding(
                    padding: EdgeInsets.all(tokens.pagePadding),
                    child: Text(
                      l10n.quranFindNoResults,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: typing ? null : _controller(rowExtent),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(
                      tokens.pagePadding / 2,
                      0,
                      tokens.pagePadding / 2,
                      AppSpacing.xl + media.viewInsets.bottom,
                    ),
                    itemExtent: rowExtent,
                    itemCount: surahs.length + (showAll ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (showAll && i == 0) {
                        return _PickerRow(
                          leading: Icon(
                            Icons.menu_book_rounded,
                            color: tokens.quranInk,
                          ),
                          title: l10n.quranFindAllSurahs,
                          subtitle: l10n.quranAyahCount(
                            context.qn(data.ayahCount),
                          ),
                          selected:
                              widget.selected == null ||
                              widget.selected == quranAllSurahsPick,
                          onTap: () =>
                              Navigator.of(context).pop(quranAllSurahsPick),
                        );
                      }
                      final s = surahs[i - (showAll ? 1 : 0)];
                      return _PickerRow(
                        leading: QuranStarBadge(
                          label: context.qn(s.number),
                          color: tokens.quranInk,
                          size: 42,
                          textStyle: theme.textTheme.labelLarge?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        title: context.surahName(s.number),
                        subtitle: [
                          s.isMakki ? l10n.quranMakki : l10n.quranMadani,
                          l10n.quranAyahCount(context.qn(s.ayahCount)),
                        ].join(' · '),
                        arabic: s.nameAr,
                        selected: s.number == widget.selected,
                        onTap: () => Navigator.of(context).pop(s.number),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.arabic,
  });

  final Widget leading;
  final String title;
  final String subtitle;
  final String? arabic;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Semantics(
      selected: selected,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Material(
          color: selected ? tokens.quranSoft : tokens.pageBackground,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding / 2),
              decoration: BoxDecoration(
                border: selected
                    ? null
                    : Border(bottom: BorderSide(color: tokens.dividerColor)),
              ),
              child: Row(
                children: [
                  SizedBox(width: 44, child: Center(child: leading)),
                  Container(
                    width: 1,
                    height: 34,
                    margin: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    color: tokens.borderColor,
                  ),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w700,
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
                  if (arabic != null)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        start: AppSpacing.sm,
                      ),
                      child: Text(
                        arabic!,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontFamily: 'Hafs',
                          fontFamilyFallback: const ['NotoNaskhArabic'],
                          fontSize: 22,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                  SizedBox(
                    width: 36,
                    child: selected
                        ? Icon(
                            Icons.check_rounded,
                            color: tokens.quranInk,
                            semanticLabel: l10n.quranFindSelected,
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
