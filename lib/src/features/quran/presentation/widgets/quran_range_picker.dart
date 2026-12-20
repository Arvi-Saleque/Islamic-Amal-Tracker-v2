import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../domain/quran_models.dart';
import '../quran_l10n.dart';
import 'quran_look.dart';
import 'quran_surah_picker.dart';

/// A surah and, if picked, its first and last ayah. One value object so
/// the same choice can open the reader now and play a range of audio
/// later.
@immutable
class QuranRangeSelection {
  const QuranRangeSelection({this.surah, this.from, this.to});

  final int? surah;
  final int? from;
  final int? to;

  bool get isEmpty => surah == null;
  bool get hasAyahs => from != null;

  /// The ayahs to read: the picked ones, or the whole surah; null with no
  /// surah or ayahs [data] does not have.
  QuranRange? range(QuranData data) {
    final s = surah;
    if (s == null) return null;
    final count = data.surah(s).ayahCount;
    final a = (from ?? 1).clamp(1, count);
    final b = (to ?? (from == null ? count : a)).clamp(a, count);
    return data.validRange(QuranRef(s, a), QuranRef(s, b));
  }

  /// Text the search box understands, for the recent searches
  /// ("আল-বাকারা ১৫০-১৫৫").
  String query(BuildContext context, QuranData data) {
    final r = range(data);
    if (r == null) return '';
    final name = context.surahName(r.start.surah);
    if (!hasAyahs) return name;
    if (r.isSingleAyah) return '$name ${context.qn(r.start.ayah)}';
    return '$name ${context.qn(r.start.ayah)}-${context.qn(r.end.ayah)}';
  }

  @override
  bool operator ==(Object other) =>
      other is QuranRangeSelection &&
      other.surah == surah &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode => Object.hash(surah, from, to);
}

/// "আয়াত বাছাই করে পড়ুন": pick a surah, then the first and last ayah
/// (from a sheet of ayah numbers, or the quick chips), then read it in the
/// reader or story mode.
class QuranRangePickerCard extends StatelessWidget {
  const QuranRangePickerCard({
    required this.data,
    required this.selection,
    required this.onChanged,
    required this.onRead,
    required this.onStory,
    super.key,
  });

  final QuranData data;
  final QuranRangeSelection selection;
  final ValueChanged<QuranRangeSelection> onChanged;
  final ValueChanged<QuranRange> onRead;
  final ValueChanged<QuranRange> onStory;

  Future<void> _pickSurah(BuildContext context) async {
    final surah = await showQuranSurahPicker(
      context,
      selected: selection.surah,
    );
    if (surah != null && surah != selection.surah) {
      onChanged(QuranRangeSelection(surah: surah));
    }
  }

  Future<void> _pickAyahs(BuildContext context) async {
    final surah = selection.surah;
    if (surah == null) {
      await _pickSurah(context);
      return;
    }
    if (!context.mounted) return;
    final picked = await showQuranAyahRangePicker(
      context,
      surah: surah,
      ayahCount: data.surah(surah).ayahCount,
      from: selection.from,
      to: selection.to,
    );
    if (picked != null) {
      onChanged(
        QuranRangeSelection(surah: surah, from: picked.from, to: picked.to),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final surah = selection.surah == null ? null : data.surah(selection.surah!);
    final range = selection.range(data);
    final count = range == null
        ? 0
        : data.indexOf(range.end) - data.indexOf(range.start) + 1;

    void quick(int from, int to) => onChanged(
      QuranRangeSelection(surah: surah!.number, from: from, to: to),
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.quranPickRangeTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (!selection.isEmpty)
                TextButton(
                  onPressed: () => onChanged(const QuranRangeSelection()),
                  style: TextButton.styleFrom(
                    foregroundColor: tokens.quranInk,
                    minimumSize: const Size(48, 40),
                  ),
                  child: Text(l10n.quranFilterReset),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Material(
            color: tokens.quranSoft,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _pickSurah(context),
              child: Container(
                constraints: const BoxConstraints(minHeight: 64),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: tokens.cardBackground,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: surah == null
                          ? Icon(
                              Icons.menu_book_rounded,
                              color: tokens.quranInk,
                              size: 20,
                            )
                          : Text(
                              context.qn(surah.number),
                              style: theme.textTheme.titleSmall?.copyWith(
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
                            l10n.quranSurahLabel,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: tokens.quranInk,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            surah == null
                                ? l10n.quranPickSurah
                                : context.surahName(surah.number),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (surah != null)
                            Text(
                              [
                                l10n.quranAyahCount(
                                  context.qn(surah.ayahCount),
                                ),
                                surah.isMakki
                                    ? l10n.quranMakki
                                    : l10n.quranMadani,
                              ].join(' · '),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: tokens.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (surah != null)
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
                    const SizedBox(width: AppSpacing.xs),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: tokens.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _AyahBox(
                  label: l10n.quranAyahFrom,
                  value: selection.from == null
                      ? null
                      : context.qn(selection.from!),
                  enabled: surah != null,
                  onTap: () => _pickAyahs(context),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _AyahBox(
                  label: l10n.quranAyahTo,
                  value: selection.from == null
                      ? null
                      : context.qn(selection.to ?? selection.from!),
                  enabled: surah != null,
                  onTap: () => _pickAyahs(context),
                ),
              ),
            ],
          ),
          if (surah != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                ActionChip(
                  label: Text(l10n.quranWholeSurah),
                  onPressed: () =>
                      onChanged(QuranRangeSelection(surah: surah.number)),
                ),
                if (surah.ayahCount > 10) ...[
                  ActionChip(
                    label: Text(l10n.quranFirstN(context.qn(10))),
                    onPressed: () => quick(1, 10),
                  ),
                  ActionChip(
                    label: Text(l10n.quranLastN(context.qn(10))),
                    onPressed: () =>
                        quick(surah.ayahCount - 9, surah.ayahCount),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: range == null ? null : () => onRead(range),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                    backgroundColor: tokens.quranAccent,
                    foregroundColor: tokens.quranOnAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.quranReadIt,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      if (range != null)
                        Text(
                          '${_shortRange(context, range)} · '
                          '${count == 1 ? l10n.quranOneAyah : l10n.quranAyahCount(context.qn(count))}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: tokens.quranOnAccent,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton(
                  onPressed: range == null ? null : () => onStory(range),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                    foregroundColor: tokens.textPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(l10n.quranStoryMode, textAlign: TextAlign.center),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.quranRangeIncludes,
            style: theme.textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  static String _shortRange(BuildContext context, QuranRange r) {
    final name = context.surahName(r.start.surah);
    if (r.isSingleAyah) return '$name ${context.qn(r.start.ayah)}';
    return '$name ${context.qn(r.start.ayah)}-${context.qn(r.end.ayah)}';
  }
}

class _AyahBox extends StatelessWidget {
  const _AyahBox({
    required this.label,
    required this.value,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final String? value;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final picked = value != null;
    return Material(
      color: tokens.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: picked ? tokens.quranAccent : tokens.borderColor,
          width: picked ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: enabled ? onTap : null,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          alignment: AlignmentDirectional.centerStart,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
              Text(
                value ?? '—',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: enabled ? tokens.textPrimary : tokens.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens the ayah numbers of [surah] as a grid: tap the first ayah, then
/// the last. Returns the pick, or null when closed.
Future<({int from, int to})?> showQuranAyahRangePicker(
  BuildContext context, {
  required int surah,
  required int ayahCount,
  int? from,
  int? to,
}) {
  return showAppBottomSheet<({int from, int to})>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: context.tokens.pageBackground,
    builder: (_) => QuranAyahRangeSheet(
      surah: surah,
      ayahCount: ayahCount,
      from: from,
      to: to,
    ),
  );
}

class QuranAyahRangeSheet extends StatefulWidget {
  const QuranAyahRangeSheet({
    required this.surah,
    required this.ayahCount,
    this.from,
    this.to,
    super.key,
  });

  final int surah;
  final int ayahCount;
  final int? from;
  final int? to;

  @override
  State<QuranAyahRangeSheet> createState() => _QuranAyahRangeSheetState();
}

class _QuranAyahRangeSheetState extends State<QuranAyahRangeSheet> {
  static const _columns = 6;
  static const _cellHeight = 48.0;
  static const _gap = 6.0;

  late int? _from = widget.from;
  late int? _to = widget.from == null ? null : (widget.to ?? widget.from);
  late final _scroll = ScrollController(
    initialScrollOffset: widget.from == null
        ? 0
        : ((widget.from! - 1) ~/ _columns - 1).clamp(0, 1000) *
              (_cellHeight + _gap),
  );

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _tap(int n) {
    setState(() {
      if (_from == null || _to != null) {
        _from = n;
        _to = null;
      } else if (n < _from!) {
        _to = _from;
        _from = n;
      } else {
        _to = n;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final from = _from;
    final to = _to;
    final count = from == null ? 0 : (to ?? from) - from + 1;
    final hint = from == null
        ? l10n.quranAyahPickStart
        : to == null
        ? l10n.quranAyahPickEnd
        : l10n.quranAyahPickDone;

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.8,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              tokens.pagePadding,
              AppSpacing.md,
              tokens.pagePadding,
              AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.quranAyahPickerTitle(context.surahName(widget.surah)),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hint,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              controller: _scroll,
              padding: EdgeInsets.fromLTRB(
                tokens.pagePadding,
                0,
                tokens.pagePadding,
                AppSpacing.md,
              ),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: _columns,
                mainAxisExtent: _cellHeight,
                mainAxisSpacing: _gap,
                crossAxisSpacing: _gap,
              ),
              itemCount: widget.ayahCount,
              itemBuilder: (context, i) {
                final n = i + 1;
                final end = n == from || n == (to ?? from);
                final inside = from != null && to != null && n > from && n < to;
                return Semantics(
                  button: true,
                  selected: end || inside,
                  label: l10n.quranAyahN(context.qn(n)),
                  child: Material(
                    color: end
                        ? tokens.quranAccent
                        : inside
                        ? tokens.quranSoft
                        : tokens.cardBackground,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: end
                            ? tokens.quranAccent
                            : inside
                            ? tokens.quranSoft
                            : tokens.borderColor,
                      ),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _tap(n),
                      child: Center(
                        child: ExcludeSemantics(
                          child: Text(
                            context.qn(n),
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: end
                                  ? tokens.quranOnAccent
                                  : inside
                                  ? tokens.quranInk
                                  : tokens.textPrimary,
                              fontWeight: end || inside
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              tokens.pagePadding,
              AppSpacing.sm,
              tokens.pagePadding,
              AppSpacing.md,
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: from == null
                        ? null
                        : () => setState(() {
                            _from = null;
                            _to = null;
                          }),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    child: Text(l10n.quranAyahPickClear),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: from == null
                        ? null
                        : () => Navigator.of(
                            context,
                          ).pop((from: from, to: to ?? from)),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      backgroundColor: tokens.quranAccent,
                      foregroundColor: tokens.quranOnAccent,
                    ),
                    child: Text(
                      count == 1
                          ? l10n.quranAyahPickConfirm(context.qn(1))
                          : l10n.quranAyahPickConfirm(context.qn(count)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
