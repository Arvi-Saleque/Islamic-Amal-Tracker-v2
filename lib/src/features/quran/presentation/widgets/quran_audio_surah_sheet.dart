import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../data/quran_audio_prefs.dart';
import '../../data/quran_repository.dart';
import '../../domain/quran_models.dart';
import '../../domain/quran_search.dart';
import '../quran_l10n.dart';
import 'quran_look.dart';
import 'quran_star_badge.dart';

/// "সূরা নির্বাচন করুন" (audio UI Scene 03): search by Bangla, English or
/// Arabic name or either digits, "সব সূরা" / "ডাউনলোড করা", and each
/// surah's download state for [choice] (reciter + quality). A tap picks
/// and closes; null when closed without a pick.
Future<int?> showQuranAudioSurahSheet(
  BuildContext context, {
  required int selected,
  required QuranAudioChoice choice,
}) {
  return showAppBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: context.tokens.pageBackground,
    builder: (_) => QuranAudioSurahSheet(selected: selected, choice: choice),
  );
}

enum _Filter { all, downloaded }

class QuranAudioSurahSheet extends ConsumerStatefulWidget {
  const QuranAudioSurahSheet({
    required this.selected,
    required this.choice,
    super.key,
  });

  final int selected;
  final QuranAudioChoice choice;

  @override
  ConsumerState<QuranAudioSurahSheet> createState() =>
      _QuranAudioSurahSheetState();
}

class _QuranAudioSurahSheetState extends ConsumerState<QuranAudioSurahSheet> {
  final _query = TextEditingController();
  ScrollController? _scroll;
  QuranSearch? _search;
  _Filter _filter = _Filter.all;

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

  /// Opens with the picked surah in view, a couple of rows from the top.
  ScrollController _controller(double rowExtent) =>
      _scroll ??= ScrollController(
        initialScrollOffset: ((widget.selected - 3) * rowExtent).clamp(
          0,
          double.infinity,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final data = ref.watch(quranDataProvider).value;
    final downloaded =
        ref.watch(quranAudioDownloadedProvider).value ??
        const QuranAudioDownloaded();
    if (data != null && _search?.data != data) _search = QuranSearch(data);
    final typing = _query.text.trim().isNotEmpty;
    var surahs = _search?.surahsMatching(_query.text) ?? const <SurahInfo>[];
    if (_filter == _Filter.downloaded) {
      surahs = [
        for (final s in surahs)
          if (downloaded.ayahsOf(widget.choice, s.number).isNotEmpty) s,
      ];
    }
    final media = MediaQuery.of(context);
    final rowExtent = _rowHeight * media.textScaler.scale(1).clamp(1.0, 1.8);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: tokens.borderColor),
    );
    final reciter = widget.choice.reciter;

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
                    l10n.quranAudioPickSurah,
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
              key: const Key('audio-surah-search'),
              controller: _query,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.quranAudioSurahSearchHint,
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
                        icon: Icon(
                          Icons.close_rounded,
                          color: tokens.textSecondary,
                        ),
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
          Padding(
            padding: EdgeInsets.fromLTRB(
              tokens.pagePadding,
              AppSpacing.sm,
              tokens.pagePadding,
              0,
            ),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                _FilterChip(
                  key: const Key('audio-filter-all'),
                  label: l10n.quranAudioFilterAll,
                  icon: Icons.check_rounded,
                  selected: _filter == _Filter.all,
                  onTap: () => setState(() => _filter = _Filter.all),
                ),
                _FilterChip(
                  key: const Key('audio-filter-downloaded'),
                  label: l10n.quranAudioFilterDownloaded,
                  icon: Icons.download_rounded,
                  selected: _filter == _Filter.downloaded,
                  onTap: () => setState(() => _filter = _Filter.downloaded),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Text(
              [
                context.isBangla ? reciter.nameBn : reciter.nameEn,
                l10n.quranAudioKbps(context.qn(widget.choice.quality.kbps)),
              ].join(' · '),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: data == null
                ? const Center(child: CircularProgressIndicator())
                : surahs.isEmpty
                ? Padding(
                    padding: EdgeInsets.all(tokens.pagePadding),
                    child: Text(
                      _filter == _Filter.downloaded && !typing
                          ? l10n.quranAudioNoDownloads
                          : l10n.quranFindNoResults,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  )
                : ListView.builder(
                    key: const Key('audio-surah-list'),
                    controller: typing || _filter != _Filter.all
                        ? null
                        : _controller(rowExtent),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(
                      tokens.pagePadding / 2,
                      0,
                      tokens.pagePadding / 2,
                      AppSpacing.xl + media.viewInsets.bottom,
                    ),
                    itemExtent: rowExtent,
                    itemCount: surahs.length,
                    itemBuilder: (context, i) {
                      final s = surahs[i];
                      final have = downloaded
                          .ayahsOf(widget.choice, s.number)
                          .length;
                      return _SurahRow(
                        key: Key('audio-surah-${s.number}'),
                        surah: s,
                        have: have,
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

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final ink = selected ? tokens.quranInk : tokens.textSecondary;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? tokens.quranSoft : tokens.pageBackground,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected
                ? tokens.quranAccent.withValues(alpha: 0.4)
                : tokens.borderColor,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected || icon != Icons.check_rounded) ...[
                    Icon(
                      selected ? Icons.check_rounded : icon,
                      size: 18,
                      color: ink,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                  Text(
                    label,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: selected ? tokens.textPrimary : ink,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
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

class _SurahRow extends StatelessWidget {
  const _SurahRow({
    required this.surah,
    required this.have,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final SurahInfo surah;

  /// Downloaded ayahs of this surah for the chosen reciter + quality.
  final int have;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final complete = have >= surah.ayahCount;
    final small = theme.textTheme.bodySmall?.copyWith(
      color: tokens.textSecondary,
    );
    // "২৮৬ আয়াত · ⬇ ১১/২৮৬ আয়াত সংরক্ষিত" on one line that never overflows.
    final subtitle = Text.rich(
      TextSpan(
        children: [
          TextSpan(text: l10n.quranAyahCount(context.qn(surah.ayahCount))),
          if (have > 0) ...[
            const TextSpan(text: ' · '),
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: 3),
                child: Icon(
                  complete
                      ? Icons.check_circle_outline_rounded
                      : Icons.download_rounded,
                  size: 15,
                  color: complete
                      ? tokens.readableOn(
                          tokens.successColor,
                          tokens.pageBackground,
                        )
                      : tokens.quranInk,
                ),
              ),
            ),
            TextSpan(
              text: complete
                  ? l10n.quranAudioSurahComplete
                  : l10n.quranAudioSurahPartial(
                      context.qn(have),
                      context.qn(surah.ayahCount),
                    ),
            ),
          ],
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: small,
    );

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
                  SizedBox(
                    width: 44,
                    child: Center(
                      child: QuranStarBadge(
                        label: context.qn(surah.number),
                        color: tokens.quranInk,
                        size: 42,
                        textStyle: theme.textTheme.labelLarge?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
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
                          context.surahName(surah.number),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle,
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: AppSpacing.sm,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 96),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerEnd,
                        child: Text(
                          surah.nameAr,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            fontFamily: 'Hafs',
                            fontFamilyFallback: const ['NotoNaskhArabic'],
                            fontSize: 22,
                            color: tokens.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 32,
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
