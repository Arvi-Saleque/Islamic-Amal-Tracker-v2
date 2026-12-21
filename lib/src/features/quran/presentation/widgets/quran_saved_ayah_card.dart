import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_mark_palette.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../data/quran_reader_store.dart';
import '../../data/quran_repository.dart';
import '../../data/quran_translation_repository.dart';
import '../../domain/quran_display.dart';
import '../../domain/quran_models.dart';
import 'quran_ayah_menu.dart';
import 'quran_ayah_view.dart';
import 'quran_collection_sheet.dart';
import 'quran_look.dart';

/// [ayah]'s Arabic and the reader's first translation (tags removed), in
/// the reader's font at [fontSize]; nulls while loading or when the ayah is
/// not valid. Watches, so call it from a build.
({String? arabic, String? meaning, QuranTextLook look}) quranAyahTexts(
  WidgetRef ref,
  QuranRef ayah, {
  double fontSize = 24,
}) {
  final data = ref.watch(quranDataProvider).value;
  final translations = ref.watch(quranShownTranslationsProvider);
  final prefs =
      ref.watch(quranReaderPrefsProvider).value ?? const QuranReaderPrefs();
  final look = QuranTextLook(
    font: prefs.effectiveFont,
    fontSize: fontSize,
    lineHeight: 1.9,
  );
  final index = data != null && data.isValid(ayah) ? data.indexOf(ayah) : null;
  final arabic = index == null ? null : ayahDisplayParts(data!, index).body;
  final meaning = index != null && translations.isNotEmpty
      ? translations.first
            .textAt(index)
            .replaceAll(RegExp(r'<[^>]+>'), '')
            .trim()
      : null;
  return (arabic: arabic, meaning: meaning, look: look);
}

/// One entry of a saved ayah's ⋯ menu.
class QuranCardAction {
  const QuranCardAction(
    this.icon,
    this.label,
    this.onSelected, {
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onSelected;
  final bool danger;
}

/// A card's ⋯ button with its [actions] (danger ones in red).
class QuranCardMenu extends StatelessWidget {
  const QuranCardMenu({required this.actions, super.key});

  final List<QuranCardAction> actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    return PopupMenuButton<int>(
      tooltip: l10n.quranMore,
      icon: Icon(Icons.more_horiz_rounded, color: tokens.textPrimary),
      onSelected: (i) => actions[i].onSelected(),
      itemBuilder: (_) => [
        for (var i = 0; i < actions.length; i++)
          PopupMenuItem(
            value: i,
            child: Row(
              children: [
                Icon(
                  actions[i].icon,
                  size: 20,
                  color: actions[i].danger
                      ? tokens.dangerColor
                      : tokens.quranInk,
                ),
                const SizedBox(width: AppSpacing.md),
                Flexible(
                  child: Text(
                    actions[i].label,
                    style: TextStyle(
                      color: actions[i].danger
                          ? tokens.dangerColor
                          : tokens.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A saved ayah as a card (screens 06 and 08): the surah and ayah with a
/// ⋯ menu, the Arabic, the reader's first translation and a [footer].
/// [tinted] gives the header the theme's light tint (screen 06); else the
/// header is plain with a bookmark mark (screen 08). Tapping the ayah
/// calls [onOpen].
class QuranSavedAyahCard extends ConsumerWidget {
  const QuranSavedAyahCard({
    required this.ayah,
    required this.actions,
    required this.onOpen,
    this.footer,
    this.label,
    this.tinted = true,
    this.leading,
    this.highlight,
    super.key,
  });

  final QuranRef ayah;
  final List<QuranCardAction> actions;
  final VoidCallback onOpen;
  final Widget? footer;

  /// The bookmark's own name from earlier versions, if it has one.
  final String? label;
  final bool tinted;

  /// Shown before the card (a drag handle while sorting).
  final Widget? leading;

  /// The ayah's highlight colour: the card takes its soft tint and an
  /// accent line at its start (screen 10).
  final AppHighlightColor? highlight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final texts = quranAyahTexts(ref, ayah);
    final look = texts.look;
    final arabic = texts.arabic;
    final meaning = texts.meaning;
    final radius = BorderRadius.circular(AppRadius.xl);

    final header = Container(
      color: tinted && highlight == null ? tokens.quranSoft : null,
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.md,
        AppSpacing.xs,
        0,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          Icon(
            tinted ? Icons.menu_book_outlined : Icons.bookmark_border_rounded,
            color: tokens.quranInk,
            size: 22,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              quranShortAyahLabel(context, ayah),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          QuranCardMenu(actions: actions),
        ],
      ),
    );

    final mark = highlight;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        if (!tinted)
          Divider(
            height: 1,
            color: tokens.borderColor,
            indent: AppSpacing.md,
            endIndent: AppSpacing.md,
          ),
        InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (label != null && label!.isNotEmpty) ...[
                  Text(
                    label!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tokens.quranInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                if (arabic != null)
                  Text(
                    look.display(arabic),
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: look.style(tokens.textPrimary),
                  )
                else
                  Text(
                    l10n.quranLoadError,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                if (meaning != null && meaning.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    meaning,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tokens.textPrimary,
                      height: 1.55,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (footer != null) ...[
          Divider(
            height: 1,
            color: tokens.borderColor,
            indent: AppSpacing.md,
            endIndent: AppSpacing.md,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.sm,
              AppSpacing.xs,
            ),
            child: footer,
          ),
        ],
      ],
    );
    final card = Material(
      color: mark == null ? tokens.cardBackground : tokens.highlightTint(mark),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: mark == null
              ? tokens.borderColor
              : tokens.highlightAccent(mark).withValues(alpha: 0.35),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: mark == null
          ? content
          : Stack(
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 4),
                  child: content,
                ),
                PositionedDirectional(
                  start: 0,
                  top: 0,
                  bottom: 0,
                  width: 4,
                  child: ColoredBox(color: tokens.highlightAccent(mark)),
                ),
              ],
            ),
    );

    if (leading == null) return card;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        leading!,
        Expanded(child: card),
      ],
    );
  }
}

/// Shares [ayah] as text (Arabic, the reader's first translation, the
/// reference and the sources), as the ayah menu's "শেয়ার" does.
Future<void> quranShareSavedAyah(
  BuildContext context,
  WidgetRef ref,
  QuranRef ayah,
) async {
  final l10n = AppLocalizations.of(context);
  final data = ref.read(quranDataProvider).value;
  if (data == null || !data.isValid(ayah)) return;
  final index = data.indexOf(ayah);
  final translations = ref.read(quranShownTranslationsProvider);
  final text = quranAyahShareText(
    context,
    ayah: ayah,
    arabic: data.textAt(index),
    kind: QuranCopyKind.both,
    translation: translations.isEmpty ? null : translations.first,
    index: index,
  );
  try {
    await SharePlus.instance.share(ShareParams(text: text));
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.quranShareFailed)));
  }
}
