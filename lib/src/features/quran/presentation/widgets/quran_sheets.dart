import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/platform/app_platform.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../../../shared/widgets/chips/premium_segmented_control.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../../settings/data/text_reading_settings_repository.dart';
import '../../../settings/presentation/widgets/arabic_font_settings_card.dart';
import '../../data/quran_download_store.dart';
import '../../data/quran_fonts.dart';
import '../../data/quran_reader_store.dart';
import '../../data/quran_repository.dart';
import '../../domain/quran_download.dart';
import '../../domain/quran_models.dart';
import '../../domain/quran_translation.dart';
import '../quran_downloads_screen.dart';
import '../quran_l10n.dart';
import 'quran_ayah_view.dart';
import 'quran_look.dart';

/// The colour of a bookmark on screen.
Color quranBookmarkColor(AppThemeTokens tokens, QuranBookmarkColor color) =>
    switch (color) {
      QuranBookmarkColor.green => tokens.success,
      QuranBookmarkColor.blue => tokens.infoColor,
      QuranBookmarkColor.amber => tokens.warningColor,
      QuranBookmarkColor.rose => tokens.dangerColor,
      QuranBookmarkColor.purple => tokens.reflectionAccent,
    };

/// What the clipboard gets: the ayah as stored, its reference and the
/// source (Tanzil's terms ask for the source).
String quranCopyText(BuildContext context, QuranRef ref, String text) {
  final l10n = AppLocalizations.of(context);
  return '$text\n\n${context.surahAyahLabel(ref)} (${ref.surah}:${ref.ayah})\n'
      '${l10n.quranCopySource}';
}

/// A bookmark's name and colour.
Future<void> showQuranBookmarkEditor({
  required BuildContext context,
  required QuranBookmark bookmark,
}) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _BookmarkEditor(bookmark: bookmark),
  );
}

class _BookmarkEditor extends ConsumerStatefulWidget {
  const _BookmarkEditor({required this.bookmark});

  final QuranBookmark bookmark;

  @override
  ConsumerState<_BookmarkEditor> createState() => _BookmarkEditorState();
}

class _BookmarkEditorState extends ConsumerState<_BookmarkEditor> {
  late final _controller = TextEditingController(text: widget.bookmark.label);
  late QuranBookmarkColor _color = widget.bookmark.color;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await ref
        .read(quranReaderStoreProvider)
        .updateBookmark(
          widget.bookmark.ref,
          label: _controller.text,
          color: _color,
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.surahAyahLabel(widget.bookmark.ref),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _controller,
            maxLength: 40,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: l10n.quranBookmarkLabelHint),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.md,
            children: [
              for (final c in QuranBookmarkColor.values)
                Semantics(
                  selected: c == _color,
                  button: true,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => setState(() => _color = c),
                    child: Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: quranBookmarkColor(tokens, c),
                          border: c == _color
                              ? Border.all(color: tokens.textPrimary, width: 3)
                              : null,
                        ),
                        child: c == _color
                            ? Icon(
                                Icons.check,
                                size: 18,
                                color: tokens.textInverse,
                              )
                            : null,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }
}

/// Asks for a page (1-604). Returns null if cancelled.
Future<int?> showQuranGoToPageDialog(BuildContext context) {
  return showDialog<int>(
    context: context,
    builder: (_) => const _GoToPageDialog(),
  );
}

class _GoToPageDialog extends StatefulWidget {
  const _GoToPageDialog();

  @override
  State<_GoToPageDialog> createState() => _GoToPageDialogState();
}

class _GoToPageDialogState extends State<_GoToPageDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final page = int.tryParse(
      AppNumberFormatter.normalizeDigits(_controller.text.trim()),
    );
    if (page == null || page < 1 || page > QuranData.pageCount) {
      setState(() => _error = AppLocalizations.of(context).quranInvalidPage);
      return;
    }
    Navigator.of(context).pop(page);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.quranGoToPage),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.go,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          hintText: l10n.quranGoToPageHint,
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.quranOpen)),
      ],
    );
  }
}

/// The reader's font and size (the Quran's own; dua pages keep theirs).
Future<void> showQuranReaderSettings(BuildContext context) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => const _ReaderSettingsSheet(),
  );
}

class _ReaderSettingsSheet extends ConsumerWidget {
  const _ReaderSettingsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final app =
        ref.watch(arabicFontSettingsProvider).value ??
        ArabicFontSettings.defaults;
    final prefs =
        ref.watch(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
    final data = ref.watch(quranDataProvider).value;
    final current = prefs.effectiveFont;
    final size = prefs.fontSizeOr(app);
    final store = ref.read(quranReaderStoreProvider);
    final downloads = ref.watch(quranDownloadsProvider).value ?? const {};
    final sample = data?.text(const QuranRef(1, 2)) ?? _fallbackSample;
    final bismillah = (data?.text(const QuranRef(1, 1)) ?? _fallbackSample)
        .split(' ')
        .take(2)
        .join(' ');
    final look = QuranTextLook(
      font: current,
      fontSize: size,
      lineHeight: prefs.lineHeightOr(app),
    );
    final translationSize = (prefs.translationSize ?? app.effective.banglaSize)
        .clamp(
          QuranReaderPrefs.minTranslationSize,
          QuranReaderPrefs.maxTranslationSize,
        )
        .toDouble();
    final labelStyle = theme.textTheme.titleSmall?.copyWith(
      color: tokens.textSecondary,
      fontWeight: FontWeight.w600,
    );
    void setSize(double value) => store.savePrefs(
      prefs.copyWith(
        fontSize: value.clamp(
          QuranReaderPrefs.minFontSize,
          QuranReaderPrefs.maxFontSize,
        ),
      ),
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ReadingCardTitle(l10n.quranReaderSettings),
          Container(
            constraints: const BoxConstraints(minHeight: 88),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: tokens.pageBackground,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: tokens.borderColor),
            ),
            child: Text(
              look.display(sample),
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              locale: const Locale('ar'),
              style: look.style(tokens.textPrimary),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.quranReadingMode, style: labelStyle),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.quranReadingModeHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          PremiumSegmentedControl<QuranReadingMode>(
            value: prefs.readingMode,
            accent: tokens.quranAccent,
            options: [
              PremiumSegmentedOption(
                value: QuranReadingMode.list,
                label: l10n.quranReadingModeList,
              ),
              PremiumSegmentedOption(
                value: QuranReadingMode.page,
                label: l10n.quranReadingModePage,
              ),
              PremiumSegmentedOption(
                value: QuranReadingMode.story,
                label: l10n.quranReadingModeStory,
              ),
            ],
            onChanged: (mode) =>
                store.savePrefs(prefs.copyWith(readingMode: mode)),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.quranArabicFont, style: labelStyle),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: QuranFont.choices.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (context, i) {
                final choice = QuranFont.choices[i];
                final selected = choice == current;
                final cardLook = QuranTextLook(
                  font: choice,
                  fontSize: 22,
                  lineHeight: 1.5,
                );
                return Semantics(
                  selected: selected,
                  button: true,
                  child: Material(
                    color: selected ? tokens.quranSoft : tokens.pageBackground,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: selected
                            ? tokens.quranAccent
                            : tokens.borderColor,
                        width: selected ? 2 : 1,
                      ),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () =>
                          store.savePrefs(prefs.copyWith(font: choice)),
                      child: SizedBox(
                        width: 104,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ExcludeSemantics(
                              child: Text(
                                cardLook.display(bismillah),
                                maxLines: 1,
                                textDirection: TextDirection.rtl,
                                style: cardLook.style(tokens.textPrimary),
                              ),
                            ),
                            Text(
                              quranFontLabel(l10n, choice),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Text(l10n.quranTextSize, style: labelStyle),
              const Spacer(),
              Text(
                AppNumberFormatter.localizeDigits(
                  '${size.round()}',
                  Localizations.localeOf(context).languageCode,
                ),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          Row(
            children: [
              IconButton.outlined(
                tooltip: l10n.arabicSmaller,
                onPressed: size <= QuranReaderPrefs.minFontSize
                    ? null
                    : () => setSize(size - 2),
                icon: const Icon(Icons.text_decrease_rounded, size: 20),
              ),
              Expanded(
                child: Slider(
                  value: size.clamp(
                    QuranReaderPrefs.minFontSize,
                    QuranReaderPrefs.maxFontSize,
                  ),
                  min: QuranReaderPrefs.minFontSize,
                  max: QuranReaderPrefs.maxFontSize,
                  divisions:
                      ((QuranReaderPrefs.maxFontSize -
                                  QuranReaderPrefs.minFontSize) /
                              2)
                          .round(),
                  activeColor: tokens.quranAccent,
                  inactiveColor: tokens.borderColor,
                  label: '${size.round()}',
                  onChanged: setSize,
                ),
              ),
              IconButton.outlined(
                tooltip: l10n.arabicBigger,
                onPressed: size >= QuranReaderPrefs.maxFontSize
                    ? null
                    : () => setSize(size + 2),
                icon: const Icon(Icons.text_increase_rounded, size: 20),
              ),
            ],
          ),
          _SizeRow(
            label: l10n.quranArabicLineSpacing,
            value: prefs.lineHeightOr(app),
            min: QuranReaderPrefs.minLineHeight,
            max: QuranReaderPrefs.maxLineHeight,
            step: 0.1,
            digits: 1,
            onChanged: (v) => store.savePrefs(prefs.copyWith(lineHeight: v)),
          ),
          const SizedBox(height: AppSpacing.sm),
          Divider(color: tokens.borderColor, height: 1),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.quranTranslationsTitle, style: labelStyle),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.quranTranslationsHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
              height: 1.5,
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: tokens.quranAccent,
            title: Text(l10n.quranShowTranslations),
            value: !prefs.translationsOff,
            onChanged: (value) =>
                store.savePrefs(prefs.copyWith(translationsOff: !value)),
          ),
          if (!prefs.translationsOff) ...[
            _TranslationOrderList(prefs: prefs, downloads: downloads),
            const SizedBox(height: AppSpacing.sm),
            _SizeRow(
              label: l10n.quranTranslationSize,
              value: translationSize,
              min: QuranReaderPrefs.minTranslationSize,
              max: QuranReaderPrefs.maxTranslationSize,
              step: 1,
              digits: 0,
              onChanged: (v) =>
                  store.savePrefs(prefs.copyWith(translationSize: v)),
            ),
          ],
          Divider(color: tokens.borderColor, height: 1),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: tokens.quranAccent,
            title: Text(l10n.quranWordByWordMode),
            subtitle: Text(l10n.quranWordByWordModeHint),
            value: prefs.wordByWord,
            onChanged: (value) =>
                store.savePrefs(prefs.copyWith(wordByWord: value)),
          ),
          Divider(color: tokens.borderColor, height: 1),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              Icons.download_for_offline_outlined,
              color: tokens.quranAccent,
            ),
            title: Text(l10n.quranDownloads),
            subtitle: Text(l10n.quranDownloadsSettingHint),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => openQuranDownloads(context),
          ),
          Divider(color: tokens.borderColor, height: 1),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: tokens.quranAccent,
            title: Text(l10n.quranFocusLine),
            subtitle: Text(l10n.quranFocusLineHint),
            value: prefs.focusLine,
            onChanged: (value) =>
                store.savePrefs(prefs.copyWith(focusLine: value)),
          ),
          if (hasAndroidNativeFeatures) ...[
            Divider(color: tokens.borderColor, height: 1),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: tokens.quranAccent,
              title: Text(l10n.quranKeepScreenOn),
              subtitle: Text(l10n.quranKeepScreenOnHint),
              value: prefs.keepScreenOn,
              onChanged: (value) =>
                  store.savePrefs(prefs.copyWith(keepScreenOn: value)),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${l10n.quranReaderFontNote} ${l10n.quranThemeNote}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// A labelled slider with its value.
class _SizeRow extends StatelessWidget {
  const _SizeRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.digits,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final double step;
  final int digits;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final style = theme.textTheme.titleSmall?.copyWith(
      color: tokens.textSecondary,
      fontWeight: FontWeight.w600,
    );
    final v = value.clamp(min, max).toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: style)),
            Text(
              AppNumberFormatter.localizeDigits(
                v.toStringAsFixed(digits),
                Localizations.localeOf(context).languageCode,
              ),
              style: theme.textTheme.titleSmall?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        Slider(
          value: v,
          min: min,
          max: max,
          divisions: ((max - min) / step).round(),
          activeColor: tokens.quranAccent,
          inactiveColor: tokens.borderColor,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

/// The translations the app has: a switch for each, the shown ones first
/// in their order (drag to change it; the first is the primary).
class _TranslationOrderList extends ConsumerWidget {
  const _TranslationOrderList({required this.prefs, required this.downloads});

  final QuranReaderPrefs prefs;
  final Map<String, QuranDownloadStatus> downloads;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final store = ref.read(quranReaderStoreProvider);
    final available = <QuranTranslationInfo>[
      ...quranTranslations,
      for (final item in quranDownloadTranslations)
        if (downloads[item.id] is QuranDownloaded) item.info,
    ];
    final byId = {for (final t in available) t.id: t};
    final picked = [
      for (final id in prefs.pickedTranslationIds)
        if (byId[id] != null) byId[id]!,
    ];
    final rest = available.where((t) => !picked.contains(t)).toList();

    Widget tile(QuranTranslationInfo t, {required bool shown, int? at}) {
      final primary = shown && at == 0;
      return Material(
        key: ValueKey('tr-${t.id}'),
        type: MaterialType.transparency,
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Switch(
            value: shown,
            activeThumbColor: tokens.quranAccent,
            onChanged: (value) =>
                store.savePrefs(prefs.withTranslation(t.id, shown: value)),
          ),
          title: Text(t.name(locale)),
          subtitle: Text(l10n.quranTranslationFrom(t.sourceName)),
          trailing: !shown
              ? null
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (primary)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.quranSoft,
                          borderRadius: BorderRadius.circular(
                            tokens.pillRadius,
                          ),
                        ),
                        child: Text(
                          l10n.quranPrimaryTranslation,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: tokens.quranInk,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      )
                    else if (picked.length > 1)
                      IconButton(
                        tooltip: l10n.quranMakePrimary,
                        onPressed: () =>
                            store.savePrefs(prefs.withPrimaryTranslation(t.id)),
                        icon: Icon(
                          Icons.star_outline_rounded,
                          color: tokens.textSecondary,
                        ),
                      ),
                    if (picked.length > 1 && at != null)
                      ReorderableDragStartListener(
                        index: at,
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          child: Icon(
                            Icons.drag_handle_rounded,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (picked.length > 1)
          Text(
            l10n.quranTranslationsOrderHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
            ),
          ),
        ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          onReorder: (from, to) {
            final ids = [for (final t in picked) t.id];
            final moved = ids.removeAt(from);
            ids.insert(to > from ? to - 1 : to, moved);
            store.savePrefs(prefs.withTranslationOrder(ids));
          },
          children: [
            for (var i = 0; i < picked.length; i++)
              tile(picked[i], shown: true, at: i),
          ],
        ),
        for (final t in rest) tile(t, shown: false),
      ],
    );
  }
}

/// Al-Fatihah 1:2 for the preview before the Quran's text has loaded.
const _fallbackSample = 'ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَـٰلَمِينَ';

/// The font's name in the picker: the app's own label for its fonts.
String quranFontLabel(AppLocalizations l10n, QuranFont font) {
  final mode = font.appMode;
  if (mode != null) return arabicFontLabel(l10n, mode);
  return switch (font.id) {
    'kitab' => l10n.quranFontKitab,
    _ => font.family,
  };
}
