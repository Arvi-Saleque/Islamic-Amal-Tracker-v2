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

/// Opens the surah list as a sheet: a search field, all / Makki / Madani,
/// and the 114 surahs. Returns the surah picked, or null.
Future<int?> showQuranSurahPicker(BuildContext context, {int? selected}) {
  return showAppBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: context.tokens.pageBackground,
    builder: (_) => _QuranSurahPickerSheet(selected: selected),
  );
}

enum _Revelation { all, makki, madani }

class _QuranSurahPickerSheet extends ConsumerStatefulWidget {
  const _QuranSurahPickerSheet({this.selected});

  final int? selected;

  @override
  ConsumerState<_QuranSurahPickerSheet> createState() =>
      _QuranSurahPickerSheetState();
}

class _QuranSurahPickerSheetState
    extends ConsumerState<_QuranSurahPickerSheet> {
  final _query = TextEditingController();
  _Revelation _filter = _Revelation.all;
  QuranSearch? _search;

  @override
  void initState() {
    super.initState();
    _query.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final data = ref.watch(quranDataProvider).value;
    if (data != null && _search?.data != data) _search = QuranSearch(data);
    final surahs = [
      for (final s in _search?.surahsMatching(_query.text) ?? <SurahInfo>[])
        if (_filter == _Revelation.all ||
            (_filter == _Revelation.makki) == s.isMakki)
          s,
    ];
    final height = MediaQuery.sizeOf(context).height * 0.88;

    return SizedBox(
      height: height,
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
                    l10n.quranPickSurah,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close_rounded, color: tokens.textSecondary),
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
                hintText: l10n.quranSurahPickerSearch,
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: tokens.cardBackground,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: tokens.borderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: tokens.borderColor),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
            child: Row(
              children: [
                for (final (value, label) in [
                  (
                    _Revelation.all,
                    l10n.quranAllSurahs(context.qn(QuranData.surahCount)),
                  ),
                  (_Revelation.makki, l10n.quranMakki),
                  (_Revelation.madani, l10n.quranMadani),
                ])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      end: AppSpacing.sm,
                    ),
                    child: ChoiceChip(
                      label: Text(label),
                      selected: _filter == value,
                      onSelected: (_) => setState(() => _filter = value),
                      selectedColor: tokens.quranSoft,
                      labelStyle: TextStyle(
                        color: _filter == value
                            ? tokens.quranInk
                            : tokens.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Expanded(
            child: data == null
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    padding: EdgeInsets.fromLTRB(
                      tokens.pagePadding,
                      0,
                      tokens.pagePadding,
                      AppSpacing.xl,
                    ),
                    itemCount: surahs.length,
                    itemBuilder: (context, i) => _SurahRow(
                      surah: surahs[i],
                      selected: surahs[i].number == widget.selected,
                      onTap: () => Navigator.of(context).pop(surahs[i].number),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SurahRow extends StatelessWidget {
  const _SurahRow({
    required this.surah,
    required this.selected,
    required this.onTap,
  });

  final SurahInfo surah;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Material(
      color: selected ? tokens.quranSoft : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            border: selected
                ? null
                : Border(bottom: BorderSide(color: tokens.dividerColor)),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? tokens.cardBackground : tokens.quranSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  context.qn(surah.number),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: tokens.quranInk,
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
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      [
                        l10n.quranAyahCount(context.qn(surah.ayahCount)),
                        surah.isMakki ? l10n.quranMakki : l10n.quranMadani,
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
                  fontSize: 20,
                  color: tokens.quranInk,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
