import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../data/quran_reader_store.dart';
import '../../domain/quran_find.dart';
import '../../domain/quran_models.dart';
import '../quran_l10n.dart';
import '../quran_navigation.dart';
import 'quran_find_results.dart';
import 'quran_look.dart';
import 'quran_star_badge.dart';
import 'quran_surah_picker.dart';

/// "আয়াত বাছুন": a surah, the first and (if wanted) the last ayah, a live
/// summary, "আয়াতগুলো পড়ুন →" and the ayahs opened here lately. Opens the
/// reader on just those ayahs; its end card offers to read on.
class QuranAyahSelect extends ConsumerStatefulWidget {
  const QuranAyahSelect({required this.data, super.key});

  final QuranData data;

  @override
  ConsumerState<QuranAyahSelect> createState() => _QuranAyahSelectState();
}

class _QuranAyahSelectState extends ConsumerState<QuranAyahSelect> {
  final _start = TextEditingController();
  final _end = TextEditingController();
  final _endFocus = FocusNode();
  int? _surah;

  @override
  void initState() {
    super.initState();
    _start.addListener(_changed);
    _end.addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _start.dispose();
    _end.dispose();
    _endFocus.dispose();
    super.dispose();
  }

  Future<void> _pickSurah() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = await showQuranSurahPicker(context, selected: _surah);
    if (picked == null || picked == quranAllSurahsPick || !mounted) return;
    setState(() {
      _surah = picked;
      // Numbers past the new surah's end are not kept.
      final count = widget.data.surah(picked).ayahCount;
      bool tooBig(String text) {
        final n = int.tryParse(AppNumberFormatter.normalizeDigits(text.trim()));
        return n != null && n > count;
      }

      if (tooBig(_start.text) || tooBig(_end.text)) {
        _start.clear();
        _end.clear();
      }
    });
  }

  Future<void> _open(QuranRange range) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await ref
        .read(quranReaderStoreProvider)
        .addRecentRange(quranRangeKey(range));
    if (!mounted) return;
    await openQuranRange(context, range);
  }

  String? _message(AppLocalizations l10n, QuranAyahInputError? error) {
    if (error == null) return null;
    final count = _surah == null ? 0 : widget.data.surah(_surah!).ayahCount;
    return switch (error) {
      QuranAyahInputError.needSurah => l10n.quranFindNeedSurah,
      QuranAyahInputError.needStart => l10n.quranFindNeedStart,
      QuranAyahInputError.zero => l10n.quranFindZero,
      QuranAyahInputError.tooBig => l10n.quranFindTooBig(context.qn(count)),
      QuranAyahInputError.endBeforeStart => l10n.quranFindEndBeforeStart,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final data = widget.data;
    final input = QuranAyahInput.check(
      data,
      surah: _surah,
      start: _start.text,
      end: _end.text,
    );
    final range = input.range;
    final recent = [
      for (final key in ref.watch(quranRecentRangesProvider).value ?? const [])
        ?quranRangeFromKey(key, data),
    ].take(5).toList();
    final labelStyle = theme.textTheme.titleMedium?.copyWith(
      color: tokens.textPrimary,
      fontWeight: FontWeight.w700,
    );
    final narrow =
        MediaQuery.sizeOf(context).width < 340 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.4;

    Widget field({
      required String label,
      required TextEditingController controller,
      required QuranAyahInputError? error,
      required TextInputAction action,
      FocusNode? focusNode,
      VoidCallback? onSubmitted,
    }) {
      final border = OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: tokens.borderColor),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: labelStyle),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: controller,
            focusNode: focusNode,
            keyboardType: TextInputType.number,
            textInputAction: action,
            onSubmitted: (_) => onSubmitted?.call(),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[0-9০-৯]')),
              LengthLimitingTextInputFormatter(3),
            ],
            style: theme.textTheme.headlineSmall?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: tokens.cardBackground,
              errorText: _message(l10n, error),
              errorMaxLines: 3,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.md,
              ),
              border: border,
              enabledBorder: border,
              focusedBorder: border.copyWith(
                borderSide: BorderSide(color: tokens.quranAccent, width: 1.6),
              ),
            ),
          ),
        ],
      );
    }

    final startField = field(
      label: l10n.quranFindStartAyah,
      controller: _start,
      error: input.startError,
      action: TextInputAction.next,
      onSubmitted: _endFocus.requestFocus,
    );
    final endField = field(
      label: l10n.quranFindEndAyah,
      controller: _end,
      error: input.endError,
      action: TextInputAction.done,
      focusNode: _endFocus,
      onSubmitted: range == null ? null : () => _open(range),
    );

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        tokens.pagePadding,
        AppSpacing.md,
        tokens.pagePadding,
        AppSpacing.xl,
      ),
      children: [
        Text(l10n.quranFindSelectSurah, style: labelStyle),
        const SizedBox(height: AppSpacing.sm),
        _SurahSelector(
          surah: _surah == null ? null : data.surah(_surah!),
          onTap: _pickSurah,
        ),
        if (input.surahError != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              _message(l10n, input.surahError)!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
        if (narrow) ...[
          startField,
          const SizedBox(height: AppSpacing.md),
          endField,
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: startField),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: endField),
            ],
          ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.quranFindEndHint,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: tokens.textSecondary,
          ),
        ),
        if (range != null) ...[
          const SizedBox(height: AppSpacing.lg),
          QuranRangePreviewCard(range: range),
        ],
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          onPressed: range == null ? null : () => _open(range),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(56),
            backgroundColor: tokens.quranAccent,
            foregroundColor: tokens.quranOnAccent,
            disabledBackgroundColor: tokens.borderColor,
            disabledForegroundColor: tokens.textSecondary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            textStyle: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  range == null || range.isSingleAyah
                      ? l10n.quranFindReadOne
                      : l10n.quranFindReadMany,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const Icon(Icons.arrow_forward_rounded),
            ],
          ),
        ),
        if (recent.isNotEmpty) ...[
          QuranFindSectionTitle(
            title: l10n.quranFindRecentRanges,
            padding: const EdgeInsets.only(
              top: AppSpacing.xl,
              bottom: AppSpacing.sm,
            ),
          ),
          for (final r in recent)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _RecentRangeRow(range: r, onTap: () => _open(r)),
            ),
        ],
      ],
    );
  }
}

class _SurahSelector extends StatelessWidget {
  const _SurahSelector({required this.surah, required this.onTap});

  final SurahInfo? surah;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final s = surah;
    return Material(
      color: tokens.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: tokens.borderColor),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              if (s == null)
                Icon(Icons.menu_book_outlined, color: tokens.quranInk, size: 30)
              else
                QuranStarBadge(
                  label: context.qn(s.number),
                  color: tokens.quranInk,
                  size: 52,
                  textStyle: theme.textTheme.titleMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              Container(
                width: 1,
                height: 44,
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                color: tokens.borderColor,
              ),
              Expanded(
                child: s == null
                    ? Text(
                        l10n.quranFindNoSurah,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.surahName(s.number),
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            l10n.quranAyahCount(context.qn(s.ayahCount)),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
              ),
              if (s != null)
                Text(
                  s.nameAr,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: 'Hafs',
                    fontFamilyFallback: const ['NotoNaskhArabic'],
                    fontSize: 26,
                    color: tokens.textPrimary,
                  ),
                ),
              const SizedBox(width: AppSpacing.sm),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                color: tokens.textPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The picked ayahs in a line or two, on a soft card with the app's
/// mosque picture drawn in the theme's accent.
class QuranRangePreviewCard extends StatelessWidget {
  const QuranRangePreviewCard({required this.range, super.key});

  final QuranRange range;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final count = range.end.ayah - range.start.ayah + 1;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: tokens.quranSoft,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            end: 0,
            top: 0,
            bottom: 0,
            width: 170,
            child: ExcludeSemantics(
              child: Opacity(
                opacity: 0.3,
                child: ShaderMask(
                  shaderCallback: (rect) => LinearGradient(
                    begin: AlignmentDirectional.centerStart.resolve(
                      Directionality.of(context),
                    ),
                    end: AlignmentDirectional.centerEnd.resolve(
                      Directionality.of(context),
                    ),
                    colors: [
                      tokens.textPrimary.withValues(alpha: 0),
                      tokens.textPrimary,
                    ],
                    stops: const [0.0, 0.7],
                  ).createShader(rect),
                  blendMode: BlendMode.dstIn,
                  child: ColorFiltered(
                    colorFilter: ColorFilter.mode(
                      tokens.quranAccent,
                      BlendMode.srcIn,
                    ),
                    child: Image.asset(
                      'assets/images/home/cover.webp',
                      fit: BoxFit.cover,
                      alignment: Alignment.centerRight,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Icon(
                  Icons.menu_book_outlined,
                  color: tokens.quranInk,
                  size: 30,
                ),
                Container(
                  width: 1,
                  height: 52,
                  margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  color: tokens.borderColor,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.surahName(range.start.surah),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        range.isSingleAyah
                            ? l10n.quranFindPreviewOne(
                                context.qn(range.start.ayah),
                              )
                            : l10n.quranFindPreviewRange(
                                context.qn(range.start.ayah),
                                context.qn(range.end.ayah),
                              ),
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (!range.isSingleAyah)
                        Text(
                          l10n.quranFindPreviewTotal(context.qn(count)),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                    ],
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

class _RecentRangeRow extends StatelessWidget {
  const _RecentRangeRow({required this.range, required this.onTap});

  final QuranRange range;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Material(
      color: tokens.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: tokens.borderColor),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Icon(Icons.history_rounded, color: tokens.quranInk),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  context.surahName(range.start.surah),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                range.isSingleAyah
                    ? l10n.quranFindRangeShort(context.qn(range.start.ayah))
                    : l10n.quranFindRangeShortMany(
                        context.qn(range.start.ayah),
                        context.qn(range.end.ayah),
                      ),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Icon(Icons.chevron_right_rounded, color: tokens.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
