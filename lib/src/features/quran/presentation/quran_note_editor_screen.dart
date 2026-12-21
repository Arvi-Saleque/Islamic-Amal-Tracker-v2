import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show Bidi;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/auth/application/auth_notifier.dart';
import '../../../../core/auth/application/auth_state.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../data/quran_reader_store.dart';
import '../domain/quran_models.dart';
import '../domain/quran_personal.dart';
import 'widgets/quran_collection_sheet.dart';
import 'widgets/quran_look.dart';
import 'widgets/quran_saved_ayah_card.dart';

/// Opens screen 05, the full-screen note editor, for [ayah] (a new note
/// or the saved one). Bookmarks are not needed for a note.
Future<void> openQuranNoteEditor(BuildContext context, QuranRef ayah) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) => QuranNoteEditorScreen(ayah: ayah),
      ),
    );

/// Who is signed in, so one person's unsaved draft never shows for
/// another on a shared phone.
final quranNoteDraftOwnerProvider = Provider<String?>((ref) {
  final auth = ref.watch(authNotifierProvider);
  return auth is AuthAuthenticated ? auth.user.id : null;
});

/// The phone-only key of an unsaved draft, per signed-in user and ayah.
String quranNoteDraftKey(String? userId, QuranRef ayah) =>
    'quran_note_draft:${userId ?? '-'}:${ayah.surah}:${ayah.ayah}';

/// Screen 05, "ব্যক্তিগত নোট": the ayah as a card that folds away while
/// the keyboard is up, the note itself (any language, many lines), the
/// privacy line and "সংরক্ষণ করুন". What is typed is kept as a draft on
/// the phone until it is saved, so leaving never loses it. The note is the
/// user's own and is never shared.
class QuranNoteEditorScreen extends ConsumerStatefulWidget {
  const QuranNoteEditorScreen({required this.ayah, super.key});

  final QuranRef ayah;

  @override
  ConsumerState<QuranNoteEditorScreen> createState() =>
      _QuranNoteEditorScreenState();
}

class _QuranNoteEditorScreenState extends ConsumerState<QuranNoteEditorScreen> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  Timer? _draftTimer;
  bool _loaded = false;
  bool _saving = false;
  bool _expanded = true;
  bool _keyboardWasUp = false;
  String _saved = '';
  late final String _draftKey;

  @override
  void initState() {
    super.initState();
    _draftKey = quranNoteDraftKey(
      ref.read(quranNoteDraftOwnerProvider),
      widget.ayah,
    );
    _controller.addListener(_changed);
    unawaited(_load());
  }

  Future<void> _load() async {
    var saved = '';
    String? draft;
    try {
      final notes = await ref.read(quranReaderStoreProvider).getNotes();
      saved = notes.where((n) => n.ref == widget.ayah).firstOrNull?.text ?? '';
    } catch (_) {}
    try {
      draft = (await SharedPreferences.getInstance()).getString(_draftKey);
    } catch (_) {}
    if (!mounted) return;
    final restore = draft != null && draft.trim().isNotEmpty && draft != saved;
    setState(() {
      _saved = saved;
      _controller.text = restore ? draft! : saved;
      _controller.selection = TextSelection.collapsed(
        offset: _controller.text.length,
      );
      _loaded = true;
    });
    if (restore) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).quranDraftRestored),
        ),
      );
    }
    if (_controller.text.isEmpty) _focus.requestFocus();
  }

  void _changed() {
    if (!_loaded) return;
    setState(() {});
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 600), _keepDraft);
  }

  Future<void> _keepDraft() async {
    final text = _controller.text;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (text == _saved || text.trim().isEmpty && _saved.isEmpty) {
        await prefs.remove(_draftKey);
      } else {
        await prefs.setString(_draftKey, text);
      }
    } catch (_) {}
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    _draftTimer?.cancel();
    try {
      await ref
          .read(quranReaderStoreProvider)
          .saveNote(widget.ayah, _controller.text);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      await _keepDraft();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.quranSaveFailed)));
      return;
    }
    _saved = _controller.text.trim();
    try {
      (await SharedPreferences.getInstance()).remove(_draftKey);
    } catch (_) {}
    if (!mounted) return;
    HapticFeedback.lightImpact();
    navigator.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            _saved.isEmpty ? l10n.quranNoteDeleted : l10n.quranNoteSaved,
          ),
        ),
      );
  }

  @override
  void dispose() {
    final pending = _draftTimer?.isActive ?? false;
    _draftTimer?.cancel();
    if (pending && _loaded) unawaited(_keepDraft());
    _controller.removeListener(_changed);
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final keyboardUp = MediaQuery.viewInsetsOf(context).bottom > 0;
    if (keyboardUp && !_keyboardWasUp) _expanded = false;
    _keyboardWasUp = keyboardUp;
    final text = _controller.text;
    final changed = text.trim() != _saved;
    final rtl = Bidi.detectRtlDirectionality(text);

    final field = TextField(
      controller: _controller,
      focusNode: _focus,
      enabled: _loaded,
      expands: true,
      maxLines: null,
      minLines: null,
      keyboardType: TextInputType.multiline,
      textCapitalization: TextCapitalization.sentences,
      textAlignVertical: TextAlignVertical.top,
      textDirection: text.trim().isEmpty
          ? null
          : (rtl ? TextDirection.rtl : TextDirection.ltr),
      style: theme.textTheme.bodyLarge?.copyWith(
        color: tokens.textPrimary,
        height: 1.6,
      ),
      decoration: InputDecoration(
        hintText: l10n.quranNoteHint,
        hintMaxLines: 4,
        hintStyle: theme.textTheme.bodyLarge?.copyWith(
          color: tokens.textSecondary,
          height: 1.6,
        ),
        filled: true,
        fillColor: tokens.cardBackground,
        contentPadding: const EdgeInsets.all(AppSpacing.md),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          borderSide: BorderSide(
            color: tokens.quranAccent.withValues(alpha: 0.55),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          borderSide: BorderSide(color: tokens.quranAccent, width: 1.6),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          borderSide: BorderSide(color: tokens.borderColor),
        ),
      ),
    );

    final heading = Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Icon(Icons.edit_outlined, color: tokens.quranInk, size: 24),
          const SizedBox(width: AppSpacing.sm),
          Text(
            l10n.quranMyNote,
            style: theme.textTheme.titleLarge?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );

    final privacy = Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.lock_outline_rounded, size: 18, color: tokens.quranInk),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              l10n.quranNotePrivate,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );

    final button = Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: QuranPrimaryButton(
        icon: Icons.check_rounded,
        label: l10n.quranSaveChoice,
        onPressed: !_loaded || _saving || !changed ? null : _save,
      ),
    );

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        backgroundColor: tokens.pageBackground,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: Icon(Icons.arrow_back_rounded, color: tokens.quranInk),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          l10n.quranNoteTitle,
          style: theme.textTheme.titleLarge?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: AppSpacing.md),
            child: Tooltip(
              message: l10n.quranNotePrivate,
              child: Icon(Icons.lock_outline_rounded, color: tokens.quranInk),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: tokens.borderColor),
        ),
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, box) {
            final card = _ReferenceCard(
              ayah: widget.ayah,
              expanded: _expanded,
              onToggle: () => setState(() => _expanded = !_expanded),
            );
            const pad = EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.md,
            );
            // A very short screen (small phone, keyboard up): the top
            // scrolls, the note keeps a usable height and "সংরক্ষণ করুন"
            // stays above the keyboard.
            final short = box.maxHeight < 340;
            return Padding(
              padding: pad,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: short
                        ? SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                card,
                                heading,
                                SizedBox(height: 140, child: field),
                              ],
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              card,
                              const SizedBox(height: AppSpacing.sm),
                              heading,
                              Expanded(child: field),
                              if (!keyboardUp) privacy,
                            ],
                          ),
                  ),
                  button,
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The ayah on top of the note: its surah and number with a fold
/// button, the Arabic and the reader's first translation.
class _ReferenceCard extends ConsumerWidget {
  const _ReferenceCard({
    required this.ayah,
    required this.expanded,
    required this.onToggle,
  });

  final QuranRef ayah;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final texts = quranAyahTexts(ref, ayah, fontSize: 26);
    return Material(
      color: tokens.quranSoft,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      clipBehavior: Clip.antiAlias,
      child: AnimatedSize(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.topCenter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.xs,
                  AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.menu_book_outlined,
                      color: tokens.quranInk,
                      size: 24,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        quranShortAyahLabel(context, ayah),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: expanded
                          ? l10n.quranHideAyahText
                          : l10n.quranShowAyahText,
                      excludeSemantics: true,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: AnimatedRotation(
                          turns: expanded ? 0 : 0.5,
                          duration: const Duration(milliseconds: 200),
                          child: Icon(
                            Icons.keyboard_arrow_up_rounded,
                            color: tokens.quranInk,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (expanded)
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.32,
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (texts.arabic != null)
                        Text(
                          texts.look.display(texts.arabic!),
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.right,
                          style: texts.look.style(tokens.textPrimary),
                        ),
                      if (texts.meaning != null &&
                          texts.meaning!.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          texts.meaning!,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: tokens.textPrimary,
                            height: 1.55,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The note under an ayah, tapped from "আমার নোট": read it, edit it
/// (screen 05), copy it or delete it (asks first, can be undone).
Future<void> showQuranNoteSheet(BuildContext context, QuranRef ayah) {
  return showAppBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (sheetContext) => _NoteSheet(parentContext: context, ayah: ayah),
  );
}

class _NoteSheet extends ConsumerWidget {
  const _NoteSheet({required this.parentContext, required this.ayah});

  final BuildContext parentContext;
  final QuranRef ayah;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final note = ref
        .watch(quranNotesProvider)
        .value
        ?.where((n) => n.ref == ayah)
        .firstOrNull;
    final text = note?.text ?? '';
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.8,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.sticky_note_2_outlined, color: tokens.quranInk),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.quranMyNote,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        quranShortAyahLabel(context, ayah),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.lock_outline_rounded,
                  size: 20,
                  color: tokens.quranInk,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Flexible(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: tokens.quranSoft,
                  borderRadius: BorderRadius.circular(AppRadius.lg + 2),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    text,
                    textDirection: Bidi.detectRtlDirectionality(text)
                        ? TextDirection.rtl
                        : TextDirection.ltr,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: tokens.textPrimary,
                      height: 1.6,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.quranNotePrivate,
              style: theme.textTheme.bodySmall?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: note == null
                        ? null
                        : () async {
                            Navigator.of(context).pop();
                            await quranConfirmDeleteNote(
                              parentContext,
                              ref,
                              ayah,
                            );
                          },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: tokens.dangerColor,
                      side: BorderSide(
                        color: tokens.dangerColor.withValues(alpha: 0.5),
                      ),
                      minimumSize: const Size.fromHeight(48),
                    ),
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: Text(l10n.delete),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                IconButton.outlined(
                  tooltip: l10n.quranNoteCopy,
                  onPressed: text.isEmpty
                      ? null
                      : () => quranCopyNote(context, text),
                  icon: Icon(Icons.copy_rounded, color: tokens.quranInk),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      openQuranNoteEditor(parentContext, ayah);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: tokens.quranAccent,
                      foregroundColor: tokens.quranOnAccent,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(l10n.edit),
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

/// Copies a note's text and says so.
Future<void> quranCopyNote(BuildContext context, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).quranNoteCopied)),
    );
}

/// Asks, then deletes [ayah]'s note with an undo. The ayah's bookmark,
/// highlight and reminder stay. True when it was deleted.
Future<bool> quranConfirmDeleteNote(
  BuildContext context,
  WidgetRef ref,
  QuranRef ayah,
) async {
  final l10n = AppLocalizations.of(context);
  final tokens = context.tokens;
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.quranDeleteNoteTitle),
      content: Text(l10n.quranDeleteNoteBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: TextButton.styleFrom(foregroundColor: tokens.dangerColor),
          child: Text(l10n.delete),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return false;
  final store = ref.read(quranReaderStoreProvider);
  final QuranNote? removed = await store.deleteNote(ayah);
  if (!context.mounted) return true;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(l10n.quranNoteDeleted),
        action: removed == null
            ? null
            : SnackBarAction(
                label: l10n.quranFindUndo,
                onPressed: () => store.restoreNote(removed),
              ),
      ),
    );
  return true;
}

/// "আমার নোট" under an ayah that has one; opens the note.
class QuranNoteTag extends StatelessWidget {
  const QuranNoteTag({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Material(
      color: tokens.quranSoft,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs + 2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.sticky_note_2_outlined,
                size: 18,
                color: tokens.quranInk,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                AppLocalizations.of(context).quranMyNote,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: tokens.quranInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
