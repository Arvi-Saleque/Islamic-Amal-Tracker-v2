import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../../settings/presentation/widgets/arabic_font_settings_card.dart';
import '../../data/quran_fonts.dart';
import '../../data/quran_reader_store.dart';
import '../../domain/quran_models.dart';
import '../quran_l10n.dart';
import 'quran_look.dart';

export 'quran_reading_settings.dart' show showQuranReaderSettings;

/// The colour of a bookmark on screen.
Color quranBookmarkColor(AppThemeTokens tokens, QuranBookmarkColor color) =>
    switch (color) {
      QuranBookmarkColor.green => tokens.success,
      QuranBookmarkColor.blue => tokens.infoColor,
      QuranBookmarkColor.amber => tokens.warningColor,
      QuranBookmarkColor.rose => tokens.dangerColor,
      QuranBookmarkColor.purple => tokens.reflectionAccent,
    };

/// A bookmark's mark in the reader and lists: the Quran's accent for the
/// default colour (screen 01's filled icon), else the colour the user
/// picked in an earlier version's "নাম আর রঙ".
Color quranBookmarkMark(AppThemeTokens tokens, QuranBookmark bookmark) =>
    bookmark.color == QuranBookmarkColor.green
    ? tokens.quranAccent
    : quranBookmarkColor(tokens, bookmark.color);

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

/// The font's name in the picker: the app's own label for its fonts.
String quranFontLabel(AppLocalizations l10n, QuranFont font) {
  final mode = font.appMode;
  if (mode != null) return arabicFontLabel(l10n, mode);
  return switch (font.id) {
    'kitab' => l10n.quranFontKitab,
    _ => font.family,
  };
}
