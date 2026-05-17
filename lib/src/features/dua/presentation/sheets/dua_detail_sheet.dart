import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../reminders/presentation/reminder_sheet.dart';
import '../../../tracker/data/tracker_repository.dart';
import '../../data/dua_repository.dart';
import '../widgets/detail_text_block.dart';
import '../widgets/dua_category_filters.dart';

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
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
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
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PremiumRoundBadge(
                  icon: duaIconForKey(widget.category?.iconKey ?? 'menu_book'),
                  color: tokens.dua,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.entry.title,
                        style: textTheme.titleLarge?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        widget.category?.name ?? l10n.dua,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l10n.addDuaToDailyAmal,
                  onPressed: () =>
                      addDuaToDailyAmal(context, ref, widget.entry),
                  icon: Icon(
                    Icons.playlist_add_check_rounded,
                    color: tokens.dua,
                  ),
                ),
                IconButton(
                  tooltip: l10n.reminder,
                  onPressed: () => showDuaReminderSheet(
                    context,
                    widget.entry,
                    widget.reminder,
                  ),
                  icon: Icon(
                    widget.reminder?.isEnabled ?? false
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_none_rounded,
                    color: tokens.dua,
                  ),
                ),
                IconButton(
                  tooltip: isFavorite ? l10n.removeFavorite : l10n.favorite,
                  onPressed: () => ref
                      .read(duaRepositoryProvider)
                      .setFavorite(
                        duaId: widget.entry.id,
                        isFavorite: !isFavorite,
                      ),
                  icon: Icon(
                    isFavorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: tokens.dua,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            PremiumPanel(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(
                widget.entry.arabicText,
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                style: textTheme.headlineMedium?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w800,
                  height: AppLineHeights.arabic,
                ),
              ),
            ),
            if (widget.entry.transliteration != null) ...[
              const SizedBox(height: AppSpacing.md),
              DetailTextBlock(
                title: l10n.transliteration,
                value: widget.entry.transliteration!,
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            DetailTextBlock(
              title: l10n.meaning,
              value: widget.entry.englishMeaning,
            ),
            if (widget.entry.banglaMeaning != null) ...[
              const SizedBox(height: AppSpacing.md),
              DetailTextBlock(
                title: l10n.banglaMeaning,
                value: widget.entry.banglaMeaning!,
              ),
            ],
            if (widget.entry.benefitNote != null) ...[
              const SizedBox(height: AppSpacing.md),
              DetailTextBlock(
                title: l10n.note,
                value: widget.entry.benefitNote!,
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            DetailTextBlock(
              title: l10n.source,
              value: widget.entry.sourceReference,
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => addDuaToDailyAmal(context, ref, widget.entry),
                icon: const Icon(Icons.playlist_add_check_rounded),
                label: Text(l10n.addDuaToDailyAmal),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            PremiumTextField(
              controller: _noteController,
              minLines: 2,
              maxLines: 4,
              labelText: l10n.personalNote,
              hintText: l10n.addPersonalNote,
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _savingNote ? null : _saveNote,
                icon: const Icon(Icons.save_outlined),
                label: Text(l10n.saveNote),
              ),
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
