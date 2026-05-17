import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../reminders/presentation/reminder_sheet.dart';
import '../../../tracker/data/tracker_repository.dart';
import '../../data/dua_repository.dart';
import '../widgets/detail/dua_arabic_card.dart';
import '../widgets/detail/dua_benefit_section.dart';
import '../widgets/detail/dua_detail_header.dart';
import '../widgets/detail/dua_personal_note_editor.dart';
import '../widgets/detail/dua_source_section.dart';
import '../widgets/detail/dua_translation_section.dart';

class DuaDetailSheet extends ConsumerStatefulWidget {
  const DuaDetailSheet({
    required this.entry,
    required this.category,
    required this.state,
    required this.reminder,
    super.key,
  });

  final DuaEntry entry;
  final DuaCategory? category;
  final DuaUserState? state;
  final ReminderRule? reminder;

  @override
  ConsumerState<DuaDetailSheet> createState() => _DuaDetailSheetState();
}

class _DuaDetailSheetState extends ConsumerState<DuaDetailSheet> {
  late final TextEditingController _noteController;
  bool _savingNote = false;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(
      text: widget.state?.personalNote ?? '',
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.viewInsetsOf(context).bottom;
    final isFavorite = widget.state?.isFavorite ?? false;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            DuaDetailHeader(
              entry: widget.entry,
              category: widget.category,
              isFavorite: isFavorite,
              reminderEnabled: widget.reminder?.isEnabled ?? false,
              onAddToAmal: () => addDuaToDailyAmal(context, ref, widget.entry),
              onReminder: () =>
                  showDuaReminderSheet(context, widget.entry, widget.reminder),
              onFavorite: () => ref
                  .read(duaRepositoryProvider)
                  .setFavorite(duaId: widget.entry.id, isFavorite: !isFavorite),
            ),
            const SizedBox(height: AppSpacing.lg),
            DuaArabicCard(arabicText: widget.entry.arabicText),
            const SizedBox(height: AppSpacing.md),
            DuaTranslationSection(entry: widget.entry),
            DuaBenefitSection(benefitNote: widget.entry.benefitNote),
            const SizedBox(height: AppSpacing.md),
            DuaSourceSection(sourceReference: widget.entry.sourceReference),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => addDuaToDailyAmal(context, ref, widget.entry),
                icon: const Icon(Icons.playlist_add_check_rounded),
                label: Text(AppLocalizations.of(context).addDuaToDailyAmal),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            DuaPersonalNoteEditor(
              controller: _noteController,
              saving: _savingNote,
              onSave: _saveNote,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveNote() async {
    setState(() => _savingNote = true);

    await ref
        .read(duaRepositoryProvider)
        .setPersonalNote(
          duaId: widget.entry.id,
          personalNote: _noteController.text,
        );

    if (mounted) {
      Navigator.of(context).pop();
    }
  }
}

Future<void> showDuaDetailSheet(
  BuildContext context,
  DuaEntry entry,
  DuaCategory? category,
  DuaUserState? state,
  ReminderRule? reminder,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => DuaDetailSheet(
      entry: entry,
      category: category,
      state: state,
      reminder: reminder,
    ),
  );
}

Future<void> showDuaReminderSheet(
  BuildContext context,
  DuaEntry entry,
  ReminderRule? reminder,
) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (context) => ReminderSheet(
      targetType: ReminderTargetType.duaEntry,
      targetId: entry.id,
      title: entry.title,
      accentColor: context.tokens.dua,
      icon: Icons.notifications_active_outlined,
      reminder: reminder,
    ),
  );
}

Future<void> addDuaToDailyAmal(
  BuildContext context,
  WidgetRef ref,
  DuaEntry entry,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final result = await ref
      .read(trackerRepositoryProvider)
      .addDuaToDailyAmal(entry);

  if (!context.mounted) {
    return;
  }

  messenger.showSnackBar(
    SnackBar(
      content: Text(
        result.wasCreated
            ? l10n.duaAddedToDailyAmal
            : l10n.duaAlreadyInDailyAmal,
      ),
    ),
  );
}
