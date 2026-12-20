import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../data/quran_download_store.dart';
import '../../data/quran_reader_store.dart';
import '../../domain/quran_download.dart';
import '../../domain/quran_find.dart';
import '../../domain/quran_models.dart';
import '../../domain/quran_translation.dart';
import '../quran_downloads_screen.dart';
import '../quran_l10n.dart';
import 'quran_look.dart';
import 'quran_surah_picker.dart';

/// The translations the word search can read now: the ones in the app and
/// the downloaded ones, in the settings' order.
List<QuranTranslationInfo> quranSearchableTranslations(
  Map<String, QuranDownloadStatus> downloads,
) => [
  ...quranTranslations,
  for (final item in quranDownloadTranslations)
    if (downloads[item.id] is QuranDownloaded) item.info,
];

/// The translator's name for [id] (a bundled or downloadable one).
String quranTranslatorName(BuildContext context, String id) {
  final code = Localizations.localeOf(context).languageCode;
  final info =
      QuranTranslationInfo.byId(id) ?? QuranDownloadItem.byId(id)?.info;
  return info?.name(code) ?? id;
}

/// The reader's own translations, by name ("আবু বকর জাকারিয়া"): what the
/// search reads when the filter names none.
String quranReaderTranslatorNames(BuildContext context, WidgetRef ref) {
  final prefs =
      ref.watch(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
  final ids = prefs.shownTranslationIds;
  return (ids.isEmpty ? quranDefaultTranslationIds : ids)
      .map((id) => quranTranslatorName(context, id))
      .join(', ');
}

/// "অনুসন্ধান ফিল্টার": surah, para, translator and whole words. Changes
/// count only after "প্রয়োগ করুন"; closing keeps [current]. Returns the
/// filter to use, or null when closed.
Future<QuranFindFilter?> showQuranFindFilterSheet(
  BuildContext context, {
  required QuranData data,
  required QuranFindFilter current,
}) {
  return showAppBottomSheet<QuranFindFilter>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: context.tokens.pageBackground,
    builder: (_) => QuranFindFilterSheet(data: data, initial: current),
  );
}

class QuranFindFilterSheet extends ConsumerStatefulWidget {
  const QuranFindFilterSheet({
    required this.data,
    required this.initial,
    super.key,
  });

  final QuranData data;
  final QuranFindFilter initial;

  @override
  ConsumerState<QuranFindFilterSheet> createState() =>
      _QuranFindFilterSheetState();
}

class _QuranFindFilterSheetState extends ConsumerState<QuranFindFilterSheet> {
  late QuranFindFilter _draft = widget.initial;

  Future<void> _pickSurah() async {
    final picked = await showQuranSurahPicker(
      context,
      selected: _draft.surah ?? quranAllSurahsPick,
      allowAll: true,
    );
    if (picked == null || !mounted) return;
    setState(
      () => _draft = _draft.copyWith(
        surah: () => picked == quranAllSurahsPick ? null : picked,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final downloads = ref.watch(quranDownloadsProvider).value ?? const {};
    final translations = quranSearchableTranslations(downloads);
    final translationId = translations.any((t) => t.id == _draft.translationId)
        ? _draft.translationId
        : null;
    final juzCount = widget.data.metadata.juzStarts.length;
    final overlaps = quranFindFilterHasAyahs(widget.data, _draft);
    final labelStyle = theme.textTheme.titleSmall?.copyWith(
      color: tokens.textPrimary,
      fontWeight: FontWeight.w600,
    );
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: tokens.borderColor),
    );
    final fieldDecoration = InputDecoration(
      filled: true,
      fillColor: tokens.cardBackground,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      border: fieldBorder,
      enabledBorder: fieldBorder,
      focusedBorder: fieldBorder.copyWith(
        borderSide: BorderSide(color: tokens.quranAccent, width: 1.4),
      ),
    );
    final valueStyle = theme.textTheme.titleMedium?.copyWith(
      color: tokens.textPrimary,
      fontWeight: FontWeight.w600,
    );

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsetsDirectional.fromSTEB(
          tokens.pagePadding,
          AppSpacing.md,
          tokens.pagePadding,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.quranFindFilter,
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
            const SizedBox(height: AppSpacing.sm),
            Text(l10n.quranFindSurahField, style: labelStyle),
            const SizedBox(height: AppSpacing.xs),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _pickSurah,
              child: InputDecorator(
                decoration: fieldDecoration.copyWith(
                  suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
                ),
                child: Text(
                  _draft.surah == null
                      ? l10n.quranFindAllSurahs
                      : context.surahName(_draft.surah!),
                  style: valueStyle,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.quranFindJuzField, style: labelStyle),
            const SizedBox(height: AppSpacing.xs),
            DropdownButtonFormField<int>(
              initialValue: _draft.juz ?? 0,
              isExpanded: true,
              decoration: fieldDecoration.copyWith(
                errorText: overlaps
                    ? null
                    : l10n.quranFindNoOverlap(
                        context.surahName(_draft.surah ?? 1),
                        context.qn(_draft.juz ?? 1),
                      ),
                errorMaxLines: 3,
              ),
              style: valueStyle,
              dropdownColor: tokens.cardBackground,
              icon: const Icon(Icons.keyboard_arrow_down_rounded),
              menuMaxHeight: 360,
              items: [
                DropdownMenuItem(value: 0, child: Text(l10n.quranFindAllJuz)),
                for (var j = 1; j <= juzCount; j++)
                  DropdownMenuItem(
                    value: j,
                    child: Text(l10n.quranJuzNumber(context.qn(j))),
                  ),
              ],
              onChanged: (j) => setState(
                () => _draft = _draft.copyWith(
                  juz: () => j == null || j == 0 ? null : j,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.quranFindTranslatorField, style: labelStyle),
            const SizedBox(height: AppSpacing.xs),
            DropdownButtonFormField<String>(
              initialValue: translationId ?? '',
              isExpanded: true,
              decoration: fieldDecoration,
              style: valueStyle,
              dropdownColor: tokens.cardBackground,
              icon: const Icon(Icons.keyboard_arrow_down_rounded),
              items: [
                DropdownMenuItem(
                  value: '',
                  child: Text(
                    quranReaderTranslatorNames(context, ref),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                for (final t in translations)
                  DropdownMenuItem(
                    value: t.id,
                    child: Text(
                      quranTranslatorName(context, t.id),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (id) => setState(
                () => _draft = _draft.copyWith(
                  translationId: () => id == null || id.isEmpty ? null : id,
                ),
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => openQuranDownloads(context),
                style: TextButton.styleFrom(
                  foregroundColor: tokens.readableOn(
                    tokens.quranAccent,
                    tokens.pageBackground,
                  ),
                  minimumSize: const Size(48, 48),
                ),
                icon: const Icon(Icons.download_for_offline_outlined, size: 20),
                label: Text(l10n.quranFindMoreTranslations),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: tokens.quranAccent,
              title: Text(
                l10n.quranFindExact,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: tokens.textPrimary,
                ),
              ),
              value: _draft.exact,
              onChanged: (v) =>
                  setState(() => _draft = _draft.copyWith(exact: v)),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () =>
                        setState(() => _draft = QuranFindFilter.none),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      foregroundColor: tokens.textPrimary,
                      side: BorderSide(color: tokens.quranAccent),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(l10n.quranFindReset),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton(
                    onPressed: overlaps
                        ? () => Navigator.of(context).pop(
                            _draft.copyWith(translationId: () => translationId),
                          )
                        : null,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      backgroundColor: tokens.quranAccent,
                      foregroundColor: tokens.quranOnAccent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(l10n.quranFindApply),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Small chips under the search box for each filter that is not the
/// default; ✕ takes that one off.
class QuranActiveFilterChips extends StatelessWidget {
  const QuranActiveFilterChips({
    required this.filter,
    required this.onChanged,
    super.key,
  });

  final QuranFindFilter filter;
  final ValueChanged<QuranFindFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    if (filter.isDefault) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final chips = <(String, QuranFindFilter)>[
      if (filter.surah != null)
        (context.surahName(filter.surah!), filter.copyWith(surah: () => null)),
      if (filter.juz != null)
        (
          l10n.quranJuzNumber(context.qn(filter.juz!)),
          filter.copyWith(juz: () => null),
        ),
      if (filter.translationId != null)
        (
          quranTranslatorName(context, filter.translationId!),
          filter.copyWith(translationId: () => null),
        ),
      if (filter.exact)
        (l10n.quranFindExactChip, filter.copyWith(exact: false)),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
      child: Row(
        children: [
          for (final (label, without) in chips)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
              child: InputChip(
                label: Text(label),
                onDeleted: () => onChanged(without),
                deleteButtonTooltipMessage: l10n.quranFindRemoveFilter(label),
                deleteIconColor: tokens.quranInk,
                backgroundColor: tokens.quranSoft,
                side: BorderSide(color: tokens.borderColor),
                shape: const StadiumBorder(),
                labelStyle: TextStyle(
                  color: tokens.quranInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
