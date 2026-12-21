import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show Bidi;

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/navigation/premium_bottom_nav_bar.dart';
import '../data/quran_reader_store.dart';
import '../domain/quran_collections.dart';
import '../domain/quran_personal.dart';
import '../domain/quran_saved_search.dart';
import 'quran_l10n.dart';
import 'quran_navigation.dart';
import 'quran_note_editor_screen.dart';
import 'widgets/quran_collection_sheet.dart';
import 'widgets/quran_list_parts.dart';
import 'widgets/quran_look.dart';
import 'widgets/quran_saved_ayah_card.dart';
import 'widgets/quran_saved_home.dart' show QuranSortButton;
import 'widgets/quran_state_views.dart';

/// Opens "আমার নোট" inside the current tab (the bottom bar stays).
Future<void> openQuranNotes(BuildContext context) => Navigator.of(
  context,
).push(MaterialPageRoute<void>(builder: (_) => const QuranNotesScreen()));

/// [notes] sorted by [sort] (newest means last edited), pinned ones on
/// top.
List<QuranNote> sortQuranNotes(List<QuranNote> notes, QuranSavedSort sort) {
  final sorted = sortQuranSaved(
    notes,
    sort,
    refOf: (n) => n.ref,
    savedAt: (n) => sort == QuranSavedSort.oldest ? n.createdAt : n.updatedAt,
  );
  return [
    for (final n in sorted)
      if (n.pinned) n,
    for (final n in sorted)
      if (!n.pinned) n,
  ];
}

/// True when [note] matches [query]: its own words or the surah's name
/// or number.
bool quranNoteMatches(QuranNote note, String query) {
  final q = query.trim();
  if (q.isEmpty) return true;
  if (note.text.toLowerCase().contains(q.toLowerCase())) return true;
  return QuranSavedQuery(q).matches(note.ref, meaning: note.text);
}

/// Screen 09, "আমার নোট": every note, last edited first (pinned on top),
/// searchable by its words or the surah, each card showing the first
/// lines, the day and "আয়াত দেখুন". Tap opens the whole note; ⋯ edits,
/// pins, copies or deletes it. Only the user sees these.
class QuranNotesScreen extends ConsumerStatefulWidget {
  const QuranNotesScreen({super.key});

  @override
  ConsumerState<QuranNotesScreen> createState() => _QuranNotesScreenState();
}

class _QuranNotesScreenState extends ConsumerState<QuranNotesScreen> {
  final _search = TextEditingController();
  QuranSavedSort _sort = QuranSavedSort.newest;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _onMenu(String action, QuranNote note) {
    final store = ref.read(quranReaderStoreProvider);
    switch (action) {
      case 'edit':
        openQuranNoteEditor(context, note.ref);
      case 'pin':
        store.setNotePinned(note.ref, pinned: !note.pinned);
      case 'copy':
        quranCopyNote(context, note.text);
      case 'delete':
        quranConfirmDeleteNote(context, ref, note.ref);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final async = ref.watch(quranNotesProvider);
    final notes = async.value ?? const <QuranNote>[];
    final shown = [
      for (final n in sortQuranNotes(notes, _sort))
        if (quranNoteMatches(n, _search.text)) n,
    ];
    final bottom = kIamBottomNavHeight + kIamFabNavGap + AppSpacing.lg;

    final controls = Padding(
      padding: EdgeInsets.fromLTRB(
        tokens.pagePadding,
        AppSpacing.md,
        tokens.pagePadding,
        AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          QuranSearchField(
            controller: _search,
            hint: l10n.quranNotesSearchHint,
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: QuranSortButton<QuranSavedSort>(
              value: _sort,
              labels: {
                QuranSavedSort.newest: l10n.quranSortRecentlyEdited,
                QuranSavedSort.oldest: l10n.quranSortOldest,
                QuranSavedSort.mushaf: l10n.quranSortMushaf,
              },
              onChanged: (s) => setState(() => _sort = s),
            ),
          ),
        ],
      ),
    );

    Widget body;
    if (async.isLoading && async.value == null) {
      body = const QuranListSkeleton();
    } else if (async.hasError && async.value == null) {
      body = Padding(
        padding: EdgeInsets.all(tokens.pagePadding),
        child: QuranStateCard(
          icon: Icons.error_outline_rounded,
          title: l10n.quranLoadError,
        ),
      );
    } else if (notes.isEmpty) {
      body = ListView(
        padding: EdgeInsets.fromLTRB(
          tokens.pagePadding,
          AppSpacing.lg,
          tokens.pagePadding,
          bottom,
        ),
        children: [
          QuranStateCard(
            icon: Icons.sticky_note_2_outlined,
            title: l10n.quranNotesEmptyTitle,
            body: l10n.quranNotesEmptyBody,
          ),
        ],
      );
    } else {
      body = ListView(
        padding: EdgeInsets.only(bottom: bottom),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          controls,
          if (shown.isEmpty)
            Padding(
              padding: EdgeInsets.all(tokens.pagePadding),
              child: QuranStateCard(
                icon: Icons.search_off_rounded,
                title: l10n.quranSavedNoMatch,
              ),
            )
          else
            for (final n in shown)
              Padding(
                key: ValueKey('note-${n.ref.surah}:${n.ref.ayah}'),
                padding: EdgeInsets.fromLTRB(
                  tokens.pagePadding,
                  0,
                  tokens.pagePadding,
                  AppSpacing.md,
                ),
                child: QuranNoteCard(
                  note: n,
                  onTap: () => showQuranNoteSheet(context, n.ref),
                  onSeeAyah: () =>
                      openQuranReader(context, n.ref, highlight: true),
                  onMenu: (a) => _onMenu(a, n),
                ),
              ),
        ],
      );
    }

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            QuranListHeader(
              icon: Icons.edit_outlined,
              title: l10n.quranMyNotes,
              subtitle: l10n.quranNotesCount(context.qn(notes.length)),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

/// A note on screen 09: the ayah with ⋯, the first lines of the note,
/// the day it was last edited and "আয়াত দেখুন".
class QuranNoteCard extends StatelessWidget {
  const QuranNoteCard({
    required this.note,
    required this.onTap,
    required this.onSeeAyah,
    required this.onMenu,
    super.key,
  });

  final QuranNote note;
  final VoidCallback onTap;
  final VoidCallback onSeeAyah;
  final ValueChanged<String> onMenu;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final menu = <QuranCardAction>[
      QuranCardAction(
        Icons.edit_outlined,
        l10n.quranEditNote,
        () => onMenu('edit'),
      ),
      QuranCardAction(
        note.pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
        note.pinned ? l10n.quranUnpin : l10n.quranPinTop,
        () => onMenu('pin'),
      ),
      QuranCardAction(
        Icons.copy_rounded,
        l10n.quranNoteCopy,
        () => onMenu('copy'),
      ),
      QuranCardAction(
        Icons.delete_outline_rounded,
        l10n.delete,
        () => onMenu('delete'),
        danger: true,
      ),
    ];
    final divider = Divider(
      height: 1,
      color: tokens.borderColor,
      indent: AppSpacing.md,
      endIndent: AppSpacing.md,
    );
    return Material(
      color: tokens.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        side: BorderSide(color: tokens.borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.md,
                AppSpacing.xs,
                0,
                AppSpacing.xs,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.menu_book_outlined,
                    color: tokens.quranInk,
                    size: 22,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      quranShortAyahLabel(context, note.ref),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (note.pinned)
                    Tooltip(
                      message: l10n.quranPinned,
                      child: Icon(
                        Icons.push_pin_rounded,
                        size: 18,
                        color: tokens.quranInk,
                      ),
                    ),
                  QuranCardMenu(actions: menu),
                ],
              ),
            ),
            divider,
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Text(
                note.text,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                textDirection: Bidi.detectRtlDirectionality(note.text)
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: tokens.textPrimary,
                  height: 1.55,
                ),
              ),
            ),
            divider,
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.lg,
                0,
                AppSpacing.xs,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      quranDayLabel(context, note.updatedAt),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: onSeeAyah,
                    style: TextButton.styleFrom(
                      foregroundColor: tokens.quranInk,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.quranSeeAyah,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const Icon(Icons.chevron_right_rounded, size: 20),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
