import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_links.dart';
import '../../../../core/utils/app_number_formatter.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../data/quran_repository.dart';
import '../../domain/quran_translation.dart';
import '../quran_l10n.dart';
import 'quran_look.dart';
import 'quran_tafsir_view.dart';

/// "আল-বাকারা • আয়াত ২" for the ayah at [index]; '' until the Quran's
/// data has loaded.
String quranAyahSubtitle(BuildContext context, WidgetRef ref, int index) {
  final data = ref.watch(quranDataProvider).value;
  if (data == null) return '';
  final at = data.refAt(index);
  return '${context.surahName(at.surah)} • '
      '${AppLocalizations.of(context).quranAyahN(context.qn(at.ayah))}';
}

/// The head every reading sheet shares (notes, tafsir, choosing a tafsir,
/// a translation's details): a soft round icon, the title, the surah and
/// ayah under it, and a close button. [onBack] puts a back arrow first,
/// for a second view inside the same sheet.
class QuranSheetHeader extends StatelessWidget {
  const QuranSheetHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onBack,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        if (onBack != null)
          IconButton(
            tooltip: l10n.quranBack,
            onPressed: onBack,
            icon: Icon(Icons.arrow_back_rounded, color: tokens.quranInk),
          )
        else
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: tokens.quranSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: tokens.quranInk),
          ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (subtitle.isNotEmpty)
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w400,
                  ),
                ),
            ],
          ),
        ),
        IconButton(
          tooltip: l10n.close,
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(Icons.close_rounded, color: tokens.quranInk),
        ),
      ],
    );
  }
}

/// A sheet's body that keeps its head and foot in place and scrolls only
/// the middle, at most [maxFraction] of the screen tall.
class QuranSheetFrame extends StatelessWidget {
  const QuranSheetFrame({
    required this.header,
    required this.body,
    this.footer,
    this.maxFraction = 0.72,
    this.minFraction = 0,
    this.bodyController,
    super.key,
  });

  /// Stays at the top (title, pickers).
  final List<Widget> header;

  /// Scrolls.
  final List<Widget> body;

  /// Stays at the bottom (the main button).
  final Widget? footer;
  final double maxFraction;
  final double minFraction;
  final ScrollController? bodyController;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: height * maxFraction,
        minHeight: height * minFraction,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: header,
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              controller: bodyController,
              padding: const EdgeInsets.fromLTRB(
                20,
                AppSpacing.sm,
                20,
                AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: body,
              ),
            ),
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                20,
                AppSpacing.xs,
                20,
                AppSpacing.md,
              ),
              child: footer,
            ),
        ],
      ),
    );
  }
}

/// The wide main button at a sheet's foot, in the reader's accent.
class QuranSheetButton extends StatelessWidget {
  const QuranSheetButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.iconAfter = false,
    super.key,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool iconAfter;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final style = FilledButton.styleFrom(
      backgroundColor: tokens.quranAccent,
      foregroundColor: tokens.quranOnAccent,
      minimumSize: const Size.fromHeight(52),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      textStyle: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    );
    final text = Flexible(
      child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
    return FilledButton(
      style: style,
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: iconAfter
            ? [text, const SizedBox(width: AppSpacing.sm), Icon(icon)]
            : [Icon(icon), const SizedBox(width: AppSpacing.sm), text],
      ),
    );
  }
}

/// A translation's name with the short accent line before it.
class QuranAccentName extends StatelessWidget {
  const QuranAccentName({required this.name, this.trailing, super.key});

  final String name;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Row(
      children: [
        Container(
          width: 16,
          height: 3,
          margin: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
          decoration: BoxDecoration(
            color: tokens.quranAccent,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Flexible(
          child: Text(
            name,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: tokens.quranInk,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// "টীকা ১  টীকা ২ ✓  টীকা ৩": picks one of an ayah's notes. Up to three
/// share the width; more scroll sideways. Hidden for a single note.
class QuranFootnoteChips extends StatelessWidget {
  const QuranFootnoteChips({
    required this.notes,
    required this.selected,
    required this.onSelect,
    super.key,
  });

  final List<QuranFootnote> notes;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    if (notes.length < 2) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    Widget chip(int i) => _NoteChip(
      label: l10n.quranFootnoteN(
        context.qn(notes[i].number == 0 ? i + 1 : notes[i].number),
      ),
      selected: i == selected,
      onTap: () => onSelect(i),
    );
    if (notes.length <= 3) {
      return Row(
        children: [
          for (var i = 0; i < notes.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            Expanded(child: chip(i)),
          ],
        ],
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < notes.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 88),
              child: chip(i),
            ),
          ],
        ],
      ),
    );
  }
}

class _NoteChip extends StatelessWidget {
  const _NoteChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final fg = selected ? tokens.quranOnAccent : tokens.textPrimary;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? tokens.quranAccent : tokens.quranSoft,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected
                ? tokens.quranAccent
                : tokens.quranAccent.withValues(alpha: 0.25),
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: fg,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (selected) ...[
                        const SizedBox(width: AppSpacing.xs),
                        Icon(Icons.check_rounded, size: 18, color: fg),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A note's text, a line of the source at a time with room between them,
/// exactly as the source writes it.
class QuranNoteBody extends StatelessWidget {
  const QuranNoteBody({
    required this.text,
    required this.languageCode,
    required this.style,
    super.key,
  });

  final String text;
  final String languageCode;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final lines = quranNoteParagraphs(text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < lines.length; i++)
          Padding(
            padding: EdgeInsets.only(
              bottom: i + 1 < lines.length ? AppSpacing.md + 2 : 0,
            ),
            child: QuranTafsirParagraph(
              text: lines[i],
              languageCode: languageCode,
              style: style,
            ),
          ),
      ],
    );
  }
}

/// A note split at its line breaks (and `<br>`), empty lines left out.
List<String> quranNoteParagraphs(String text) => [
  for (final part in text.split(RegExp(r'\n|<br\s*/?>', caseSensitive: false)))
    if (part.replaceAll(RegExp(r'<[^>]+>'), '').trim().isNotEmpty) part.trim(),
];

/// The notes of [translation] on the ayah at [index], in a sheet that
/// opens at the note numbered [number] (the first when null). Its head
/// and note picker stay; only the note scrolls. "পূর্ণ পর্দায় পড়ুন" opens
/// the note on a page of its own; back from there returns here.
Future<void> showQuranFootnotes({
  required BuildContext context,
  required QuranTranslation translation,
  required int index,
  int? number,
}) {
  final notes = translation.footnoteListAt(index);
  if (notes.isEmpty) return Future.value();
  var start = notes.indexWhere((n) => n.number == number);
  if (start < 0) start = 0;
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _FootnoteSheet(
      translation: translation,
      index: index,
      notes: notes,
      start: start,
    ),
  );
}

/// The old name: the notes of one ayah, opened at the first.
Future<void> showQuranFootnote({
  required BuildContext context,
  required QuranTranslation translation,
  required int index,
}) => showQuranFootnotes(
  context: context,
  translation: translation,
  index: index,
);

class _FootnoteSheet extends ConsumerStatefulWidget {
  const _FootnoteSheet({
    required this.translation,
    required this.index,
    required this.notes,
    required this.start,
  });

  final QuranTranslation translation;
  final int index;
  final List<QuranFootnote> notes;
  final int start;

  @override
  ConsumerState<_FootnoteSheet> createState() => _FootnoteSheetState();
}

class _FootnoteSheetState extends ConsumerState<_FootnoteSheet> {
  late int _selected = widget.start;
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _select(int i) {
    setState(() => _selected = i);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _openFull() async {
    final picked = await Navigator.of(context, rootNavigator: true).push<int>(
      MaterialPageRoute(
        builder: (_) => QuranFootnoteScreen(
          translation: widget.translation,
          index: widget.index,
          start: _selected,
        ),
      ),
    );
    if (picked != null && mounted && picked != _selected) _select(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final info = widget.translation.info;
    return QuranSheetFrame(
      bodyController: _scroll,
      header: [
        QuranSheetHeader(
          icon: Icons.sticky_note_2_outlined,
          title: l10n.quranFootnotes,
          subtitle: quranAyahSubtitle(context, ref, widget.index),
        ),
        const SizedBox(height: AppSpacing.md),
        QuranAccentName(name: info.name(locale)),
        if (widget.notes.length > 1) ...[
          const SizedBox(height: AppSpacing.md),
          QuranFootnoteChips(
            notes: widget.notes,
            selected: _selected,
            onSelect: _select,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        Divider(color: context.tokens.dividerColor, height: 1),
        const SizedBox(height: AppSpacing.md),
      ],
      body: [
        QuranNoteBody(
          key: ValueKey(_selected),
          text: widget.notes[_selected].text,
          languageCode: info.languageCode,
          style: quranLongTextStyle(context, ref),
        ),
      ],
      footer: QuranSheetButton(
        label: l10n.quranReadFullScreen,
        icon: Icons.fullscreen_rounded,
        onPressed: _openFull,
      ),
    );
  }
}

/// One ayah's notes on a page of their own, for a long read: the
/// translator, the note picker, the note, and the previous or next note
/// at the foot. Pops with the note shown last, so the sheet under it
/// follows.
class QuranFootnoteScreen extends ConsumerStatefulWidget {
  const QuranFootnoteScreen({
    required this.translation,
    required this.index,
    this.start = 0,
    super.key,
  });

  final QuranTranslation translation;
  final int index;

  /// The note to open at, by its place in the ayah's notes.
  final int start;

  @override
  ConsumerState<QuranFootnoteScreen> createState() =>
      _QuranFootnoteScreenState();
}

class _QuranFootnoteScreenState extends ConsumerState<QuranFootnoteScreen> {
  late final List<QuranFootnote> _notes = widget.translation.footnoteListAt(
    widget.index,
  );
  late int _selected = widget.start.clamp(0, _notes.length - 1);
  final _scroll = ScrollController();
  final _compact = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() => _compact.value = _scroll.offset > 24);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _compact.dispose();
    super.dispose();
  }

  void _select(int i) {
    setState(() => _selected = i);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final info = widget.translation.info;
    final many = _notes.length > 1;
    final subtitle = quranAyahSubtitle(context, ref, widget.index);
    return PopScope<int>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_selected);
      },
      child: Scaffold(
        backgroundColor: tokens.pageBackground,
        body: SafeArea(
          bottom: !many,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ValueListenableBuilder<bool>(
                valueListenable: _compact,
                builder: (context, compact, _) => AnimatedPadding(
                  duration: const Duration(milliseconds: 180),
                  padding: EdgeInsets.symmetric(
                    vertical: compact ? 0 : AppSpacing.xs,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: l10n.quranBack,
                        onPressed: () => Navigator.of(context).pop(_selected),
                        icon: Icon(
                          Icons.arrow_back_rounded,
                          color: tokens.quranInk,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              l10n.quranFootnotes,
                              style:
                                  (compact
                                          ? theme.textTheme.titleMedium
                                          : theme.textTheme.titleLarge)
                                      ?.copyWith(
                                        color: tokens.textPrimary,
                                        fontWeight: FontWeight.w700,
                                      ),
                            ),
                            if (!compact && subtitle.isNotEmpty)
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
                      QuranTextSizeButton(
                        onPressed: () => showQuranLongTextSettings(context),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                    ],
                  ),
                ),
              ),
              Divider(color: tokens.dividerColor, height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, AppSpacing.lg, 20, 0),
                child: QuranAccentName(name: info.name(locale)),
              ),
              if (many)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, AppSpacing.md, 20, 0),
                  child: QuranFootnoteChips(
                    notes: _notes,
                    selected: _selected,
                    onSelect: _select,
                  ),
                ),
              Expanded(
                child: SingleChildScrollView(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(
                    20,
                    AppSpacing.lg,
                    20,
                    AppSpacing.xl,
                  ),
                  child: QuranNoteBody(
                    key: ValueKey(_selected),
                    text: _notes[_selected].text,
                    languageCode: info.languageCode,
                    style: quranLongTextStyle(context, ref),
                  ),
                ),
              ),
              if (many)
                QuranPrevNextBar(
                  previousLabel: l10n.quranPrevNote,
                  nextLabel: l10n.quranNextNote,
                  middle: Text(
                    '${context.qn(_selected + 1)} / ${context.qn(_notes.length)}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: tokens.textPrimary,
                    ),
                  ),
                  onPrevious: _selected > 0
                      ? () => _select(_selected - 1)
                      : null,
                  onNext: _selected + 1 < _notes.length
                      ? () => _select(_selected + 1)
                      : null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The flat foot of a reading page: "‹ আগের …" | middle | "পরের … ›",
/// with a hairline above.
class QuranPrevNextBar extends StatelessWidget {
  const QuranPrevNextBar({
    required this.previousLabel,
    required this.nextLabel,
    required this.middle,
    required this.onPrevious,
    required this.onNext,
    this.onMiddle,
    super.key,
  });

  final String previousLabel;
  final String nextLabel;
  final Widget middle;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback? onMiddle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    Widget side(String label, VoidCallback? onTap, {required bool next}) {
      final color = onTap == null ? tokens.textMuted : tokens.quranInk;
      final icon = Icon(
        next ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
        color: color,
      );
      final text = Flexible(
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
      return Expanded(
        flex: 3,
        child: Semantics(
          button: true,
          enabled: onTap != null,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                mainAxisAlignment: next
                    ? MainAxisAlignment.end
                    : MainAxisAlignment.start,
                children: next ? [text, icon] : [icon, text],
              ),
            ),
          ),
        ),
      );
    }

    return Material(
      color: tokens.pageBackground,
      child: SafeArea(
        top: false,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: tokens.dividerColor)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              children: [
                side(previousLabel, onPrevious, next: false),
                Expanded(
                  flex: 2,
                  child: InkWell(
                    onTap: onMiddle,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Center(
                        child: FittedBox(fit: BoxFit.scaleDown, child: middle),
                      ),
                    ),
                  ),
                ),
                side(nextLabel, onNext, next: true),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Aa": the text size and spacing of long reading text.
class QuranTextSizeButton extends StatelessWidget {
  const QuranTextSizeButton({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return IconButton(
      tooltip: AppLocalizations.of(context).quranLongTextSettings,
      onPressed: onPressed,
      icon: Text(
        'Aa',
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          color: tokens.quranInk,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// One row of a details sheet: a label, and its value; [stacked] puts the
/// value under the label, large (a name).
class QuranInfoRow extends StatelessWidget {
  const QuranInfoRow({
    required this.label,
    required this.value,
    this.stacked = false,
    super.key,
  });

  final String label;
  final String value;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final labelText = Text(
      label,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: tokens.textSecondary,
        fontWeight: FontWeight.w400,
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.dividerColor)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md + 2),
        child: stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  labelText,
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    value,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w600,
                      height: 1.5,
                    ),
                  ),
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  labelText,
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Text(
                      value,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w400,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// "বাংলা", "ইংরেজি", or the code for any other language.
String quranLanguageName(AppLocalizations l10n, String code) => switch (code) {
  'bn' => l10n.quranLanguageBn,
  'en' => l10n.quranLanguageEn,
  _ => code,
};

/// "QuranEnc.com" for QuranEnc, else the source's own name.
String quranSourceLabel(QuranTranslationInfo info) =>
    isQuranEncSource(info) ? 'QuranEnc.com' : info.sourceName;

/// What the credits page says of a translation, if it says anything.
String? quranTranslationAbout(AppLocalizations l10n, String id) => switch (id) {
  'bengali_zakaria' => l10n.quranAckTranslationZakaria,
  'bn.bengali' => l10n.quranAckTranslationKhan,
  'en.sahih' => l10n.quranAckTranslationSaheeh,
  'bn-taisirul-quran-simple' ||
  'bn-sheikh-mujibur-rahman-simple' ||
  'bn-rawai-al-bayan-simple' ||
  'ben_zohurulhoque' => l10n.quranAckTranslationMoreBn,
  _ => null,
};

/// The details of one translation (screen "অনুবাদের তথ্য"): its translator,
/// language, version, source and credit, from what the app knows of it;
/// a row with nothing to say is left out. Read from the phone, so it
/// shows offline too. "মূল উৎস দেখুন" opens the source's page.
Future<void> showQuranTranslationInfo({
  required BuildContext context,
  required QuranTranslation translation,
  required int index,
}) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (sheetContext) => Consumer(
      builder: (sheetContext, ref, _) {
        final l10n = AppLocalizations.of(sheetContext);
        final locale = Localizations.localeOf(sheetContext).languageCode;
        final info = translation.info;
        final version = translation.version.trim();
        final about = quranTranslationAbout(l10n, info.id);
        return QuranSheetFrame(
          header: [
            QuranSheetHeader(
              icon: Icons.info_outline_rounded,
              title: l10n.quranTranslationInfo,
              subtitle: quranAyahSubtitle(sheetContext, ref, index),
            ),
            const SizedBox(height: AppSpacing.sm),
            Divider(color: sheetContext.tokens.dividerColor, height: 1),
          ],
          body: [
            QuranInfoRow(
              label: l10n.quranInfoTranslator,
              value: info.name(locale),
              stacked: true,
            ),
            QuranInfoRow(
              label: l10n.quranInfoLanguage,
              value: quranLanguageName(l10n, info.languageCode),
            ),
            if (version.isNotEmpty)
              QuranInfoRow(
                label: l10n.quranInfoVersion,
                value: AppNumberFormatter.localizeDigits(version, locale),
              ),
            if (info.sourceName.isNotEmpty)
              QuranInfoRow(
                label: l10n.quranInfoSource,
                value: quranSourceLabel(info),
              ),
            if (about != null)
              QuranInfoRow(
                label: l10n.quranInfoCredit,
                value: about,
                stacked: true,
              ),
          ],
          footer: info.sourceUrl.isEmpty
              ? null
              : QuranSheetButton(
                  label: l10n.quranOpenSource,
                  icon: Icons.open_in_new_rounded,
                  iconAfter: true,
                  onPressed: () => openAppLink(sheetContext, info.sourceUrl),
                ),
        );
      },
    ),
  );
}

/// Tells [onSize] the height its child was laid out at, after each layout
/// that changes it: a floating bar's real height, so the text under it
/// starts below it whatever the text size.
class QuranSizeReporter extends SingleChildRenderObjectWidget {
  const QuranSizeReporter({
    required this.onHeight,
    required super.child,
    super.key,
  });

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderQuranSizeReporter(onHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderQuranSizeReporter renderObject,
  ) {
    renderObject.onHeight = onHeight;
  }
}

class RenderQuranSizeReporter extends RenderProxyBox {
  RenderQuranSizeReporter(this.onHeight);

  ValueChanged<double> onHeight;
  double? _last;

  @override
  void performLayout() {
    super.performLayout();
    final height = size.height;
    if (height == _last) return;
    _last = height;
    WidgetsBinding.instance.addPostFrameCallback((_) => onHeight(height));
  }
}

/// A strip of the page's colour over the status bar (or the system
/// navigation bar), so text scrolling under a hidden bar never runs
/// beneath the phone's own icons.
class QuranSystemBarStrip extends StatelessWidget {
  const QuranSystemBarStrip({required this.top, super.key});

  /// The status bar's strip; else the navigation bar's.
  final bool top;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final height = top ? padding.top : padding.bottom;
    if (height <= 0) return const SizedBox.shrink();
    return IgnorePointer(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: ColoredBox(color: context.tokens.pageBackground),
      ),
    );
  }
}
