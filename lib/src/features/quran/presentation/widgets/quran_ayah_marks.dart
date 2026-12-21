import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_mark_palette.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../data/quran_reader_store.dart';
import '../../domain/quran_models.dart';
import '../quran_note_editor_screen.dart';
import 'quran_highlight_sheet.dart';
import 'quran_look.dart';
import 'quran_reminder_sheet.dart';
import 'quran_saved_ayah_card.dart';

/// The end of a saved ayah's card (screens 06 and 08): "নোট" (opens the
/// note, or writes one) and the highlight pen in the ayah's colour.
class QuranAyahMarks extends ConsumerWidget {
  const QuranAyahMarks({
    required this.ayah,
    this.leadingLine = true,
    super.key,
  });

  final QuranRef ayah;

  /// A thin line before "নোট".
  final bool leadingLine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final hasNote =
        ref.watch(quranNotesProvider).value?.any((n) => n.ref == ayah) ?? false;
    final color = ref.watch(quranHighlightColorsProvider)[ayah];
    final line = SizedBox(
      height: 24,
      child: VerticalDivider(width: AppSpacing.md, color: tokens.borderColor),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (leadingLine) line,
        TextButton.icon(
          onPressed: () => hasNote
              ? showQuranNoteSheet(context, ayah)
              : openQuranNoteEditor(context, ayah),
          style: TextButton.styleFrom(
            foregroundColor: hasNote ? tokens.quranInk : tokens.textSecondary,
            minimumSize: const Size(48, 44),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          ),
          icon: Icon(
            hasNote ? Icons.sticky_note_2_rounded : Icons.edit_outlined,
            size: 20,
          ),
          label: Text(
            l10n.quranNotesCard,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        line,
        IconButton(
          tooltip: color == null
              ? l10n.quranHighlightAction
              : quranHighlightColorLabel(l10n, color),
          onPressed: () => showQuranHighlightSheet(context, ayah),
          icon: Icon(
            color == null
                ? Icons.border_color_outlined
                : Icons.border_color_rounded,
            color: color == null
                ? tokens.textSecondary
                : tokens.highlightInk(color),
          ),
        ),
      ],
    );
  }
}

/// A saved ayah's ⋯ rows for its own marks: highlight, note (write or
/// edit) and reminder. Call from a build.
List<QuranCardAction> quranMarkActions(
  BuildContext context,
  WidgetRef ref,
  QuranRef ayah,
) {
  final l10n = AppLocalizations.of(context);
  final hasNote =
      ref.watch(quranNotesProvider).value?.any((n) => n.ref == ayah) ?? false;
  return [
    QuranCardAction(
      Icons.border_color_outlined,
      l10n.quranHighlightAction,
      () => showQuranHighlightSheet(context, ayah),
    ),
    QuranCardAction(
      hasNote ? Icons.sticky_note_2_outlined : Icons.edit_note_rounded,
      hasNote ? l10n.quranEditNote : l10n.quranWriteNote,
      () => openQuranNoteEditor(context, ayah),
    ),
    QuranCardAction(
      Icons.notifications_none_rounded,
      l10n.quranSetReminder,
      () => showQuranReminderSheet(context, ayah),
    ),
  ];
}
