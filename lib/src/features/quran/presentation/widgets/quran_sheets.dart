import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../quran_share_image.dart';
import 'quran_ayah_view.dart';
import 'quran_look.dart';
import 'quran_tafsir_view.dart';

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

void _snack(BuildContext context, String message) {
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Long-press on an ayah: copy, bookmark, the bookmark's name and colour.
Future<void> showQuranAyahActions({
  required BuildContext context,
  required WidgetRef ref,
  required QuranRef ayah,
  required String text,
  int? index,
}) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (sheetContext) => Consumer(
      builder: (sheetContext, sheetRef, _) {
        final l10n = AppLocalizations.of(sheetContext);
        final tokens = sheetContext.tokens;
        final bookmarks =
            sheetRef.watch(quranBookmarksProvider).value ?? const [];
        final bookmark = bookmarks.where((b) => b.ref == ayah).firstOrNull;
        final store = sheetRef.read(quranReaderStoreProvider);
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                child: Text(
                  sheetContext.surahAyahLabel(ayah),
                  style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              ListTile(
                leading: Icon(Icons.copy_rounded, color: tokens.textSecondary),
                title: Text(l10n.quranCopyAyah),
                onTap: () async {
                  await Clipboard.setData(
                    ClipboardData(
                      text: quranCopyText(sheetContext, ayah, text),
                    ),
                  );
                  if (!sheetContext.mounted) return;
                  Navigator.of(sheetContext).pop();
                  _snack(context, l10n.quranCopied);
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.image_outlined,
                  color: tokens.textSecondary,
                ),
                title: Text(l10n.quranShareImage),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  openQuranAyahImage(context, ayah);
                },
              ),
              if (index != null)
                ListTile(
                  leading: Icon(
                    Icons.menu_book_rounded,
                    color: tokens.textSecondary,
                  ),
                  title: Text(l10n.quranTafsir),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    showQuranTafsir(
                      context: context,
                      index: index,
                      title: context.surahAyahLabel(ayah),
                    );
                  },
                ),
              ListTile(
                leading: Icon(
                  bookmark == null
                      ? Icons.bookmark_add_outlined
                      : Icons.bookmark_remove_outlined,
                  color: tokens.dua,
                ),
                title: Text(
                  bookmark == null
                      ? l10n.quranBookmarkAdd
                      : l10n.quranBookmarkRemove,
                ),
                onTap: () async {
                  HapticFeedback.lightImpact();
                  if (bookmark == null) {
                    await store.addBookmark(ayah);
                  } else {
                    await store.removeBookmark(ayah);
                  }
                  if (!sheetContext.mounted) return;
                  Navigator.of(sheetContext).pop();
                  _snack(
                    context,
                    bookmark == null
                        ? l10n.quranBookmarkAdded
                        : l10n.quranBookmarkRemoved,
                  );
                },
              ),
              if (bookmark != null)
                ListTile(
                  leading: Icon(
                    Icons.edit_outlined,
                    color: tokens.textSecondary,
                  ),
                  title: Text(l10n.quranBookmarkEdit),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    showQuranBookmarkEditor(
                      context: context,
                      bookmark: bookmark,
                    );
                  },
                ),
            ],
          ),
        );
      },
    ),
  );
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
    final look = QuranTextLook(font: current, fontSize: size, lineHeight: 2);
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
          for (final t in [
            ...quranTranslations,
            for (final item in quranDownloadTranslations)
              if (downloads[item.id] is QuranDownloaded) item.info,
          ])
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: tokens.quranAccent,
              title: Text(t.name(Localizations.localeOf(context).languageCode)),
              subtitle: Text(l10n.quranTranslationFrom(t.sourceName)),
              value: prefs.shownTranslationIds.contains(t.id),
              onChanged: (value) =>
                  store.savePrefs(prefs.withTranslation(t.id, shown: value)),
            ),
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
