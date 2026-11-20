import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/database/routine_time_key.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../settings/data/text_reading_settings_repository.dart';
import '../../../settings/presentation/widgets/arabic_font_settings_card.dart'
    show arabicFontLabel, saveReadingSettings;
import '../../../reminders/presentation/reminder_sheet.dart';
import '../../../tracker/data/tracker_repository.dart';
import '../../data/dua_repository.dart';
import '../../utils/dua_l10n_helper.dart';
import '../providers/selected_dua_filter_controller.dart';
import '../../../routines/presentation/sheets/routine_slot_picker_dialog.dart';
import '../../../routines/presentation/models/routine_slot_pick_result.dart';
import '../../../routine_times/data/routine_amal_set.dart';
import '../../../routine_times/routine_times_providers.dart';

import '../widgets/dua_detail_header.dart';
import '../widgets/dua_arabic_card.dart';
import '../widgets/dua_meaning_section.dart';
import '../widgets/dua_transliteration_section.dart';
import '../widgets/dua_source_section.dart';
import '../widgets/dua_note_card.dart';
import '../widgets/dua_detail_action_bar.dart';
import '../widgets/dua_personal_note_field.dart';

/// Maps specific seeded Duas to recommended repetition counts.
int getRecommendedCount(String duaId) {
  if (duaId == 'dua_la_ilaha_illa_anta') return 7;
  if (duaId == 'dua_rabbi_zidni_ilma') return 3;
  if (duaId == 'dua_rabbana_atina') return 3;
  if (duaId == 'dua_rabbana_zalamna') return 3;
  return 1; // Default count is 1
}

class DuaDetailSheet extends ConsumerStatefulWidget {
  const DuaDetailSheet({
    required this.entry,
    required this.category,
    required this.state,
    required this.reminder,
    this.searchQuery = '',
    this.accentColor,
    this.embedded = false,
    super.key,
  });

  /// Shown inside a page (the routine's dua reader) instead of a bottom
  /// sheet: no sheet corners or height cap, it fills its space, and the
  /// action dock is left out (favourite and reminder stay in the header).
  final bool embedded;

  final DuaEntry entry;
  final DuaCategory? category;
  final DuaUserState? state;
  final ReminderRule? reminder;
  final String searchQuery;
  final Color? accentColor;

  @override
  ConsumerState<DuaDetailSheet> createState() => _DuaDetailSheetState();
}

class _DuaDetailSheetState extends ConsumerState<DuaDetailSheet> {
  String _getFontDisplayName(
    BuildContext context,
    ArabicFontSettings settings,
  ) => arabicFontLabel(AppLocalizations.of(context), settings.fontMode);

  PopupMenuItem<ArabicFontSettings> _buildFontMenuItem(
    BuildContext context,
    ArabicFontSettings current,
    ArabicFontMode fontMode,
    String label,
  ) {
    return PopupMenuItem(
      value: current.copyWith(fontMode: fontMode),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }

  late final TextEditingController _noteController;
  bool _savingNote = false;

  /// IndoPak Quran text has marks only the IndoPak font draws, so its font
  /// can't change: say why, and offer the Uthmani text instead.
  Future<void> _showIndoPakFontNote(ArabicFontSettings fontSettings) async {
    final l10n = AppLocalizations.of(context);
    final chosen = fontSettings.fontMode == ArabicFontMode.noorehuda
        ? ArabicFontMode.noorehudaText
        : fontSettings.fontMode;
    final showUthmani = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.indopakFontDialogTitle),
        content: Text(
          l10n.indopakFontDialogBody(arabicFontLabel(l10n, chosen)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.indopakFontOk),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.indopakFontShowUthmani),
          ),
        ],
      ),
    );
    if (showUthmani != true || !mounted) return;
    await saveReadingSettings(
      ref,
      fontSettings.copyWith(scriptMode: ArabicScriptMode.uthmani),
    );
  }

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

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.viewInsetsOf(context).bottom;

    final states =
        ref.watch(duaStatesProvider).whenOrNull(data: (v) => v) ??
        const <DuaUserState>[];
    final reminders =
        ref.watch(duaReminderRulesProvider).whenOrNull(data: (v) => v) ??
        const <ReminderRule>[];

    DuaUserState? currentState = widget.state;
    for (final s in states) {
      if (s.duaId == widget.entry.id) {
        currentState = s;
        break;
      }
    }

    ReminderRule? currentReminder = widget.reminder;
    for (final r in reminders) {
      if (r.targetId == widget.entry.id) {
        currentReminder = r;
        break;
      }
    }

    final isFavorite = currentState?.isFavorite ?? false;
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final colorScheme = Theme.of(context).colorScheme;

    final localizedTitle = DuaL10nHelper.entryTitle(context, widget.entry);
    final localizedMeaning = DuaL10nHelper.entryMeaning(context, widget.entry);
    final localizedTransliteration = DuaL10nHelper.entryTransliteration(
      context,
      widget.entry,
    );
    final localizedSource = DuaL10nHelper.withAyahPartLabel(
      context,
      widget.entry,
      DuaL10nHelper.entrySourceReference(context, widget.entry),
    );
    final localizedNote = DuaL10nHelper.entryNote(context, widget.entry);
    final hasMeaning = localizedMeaning.isNotEmpty;
    final hasTransliteration = localizedTransliteration.isNotEmpty;
    final hasBenefit = localizedNote.isNotEmpty;
    final hasSource = localizedSource.isNotEmpty;

    final recommendedCount = getRecommendedCount(widget.entry.id);
    final categoryName = widget.category != null
        ? DuaL10nHelper.localizeCategoryName(
            context,
            widget.category!,
            fallback: l10n.dua,
          )
        : l10n.dua;

    final accentColor = widget.accentColor ?? tokens.dua;

    final corners = widget.embedded
        ? BorderRadius.zero
        : const BorderRadius.vertical(top: Radius.circular(24));
    return Container(
      constraints: widget.embedded
          ? null
          : BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.92),
      decoration: BoxDecoration(
        color: tokens.pageBackground,
        borderRadius: corners,
      ),
      child: ClipRRect(
        borderRadius: corners,
        child: Column(
          mainAxisSize: widget.embedded ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Refined Top Header Card
            DuaDetailHeader(
              title: localizedTitle,
              categoryName: categoryName,
              iconKey: widget.category?.iconKey ?? 'menu_book',
              isFavorite: isFavorite,
              hasReminder: currentReminder?.isEnabled ?? false,
              onFavoriteTap: () => ref
                  .read(duaRepositoryProvider)
                  .setFavorite(duaId: widget.entry.id, isFavorite: !isFavorite),
              onReminderTap: () =>
                  showDuaReminderSheet(context, widget.entry, currentReminder),
              accentColor: accentColor,
              favoriteTooltip: isFavorite ? l10n.removeFavorite : l10n.favorite,
              reminderTooltip: l10n.reminder,
              searchQuery: widget.searchQuery,
              showHandle: !widget.embedded,
            ),

            // Scrollable Content
            Flexible(
              fit: widget.embedded ? FlexFit.tight : FlexFit.loose,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.only(
                  left: AppSpacing.lg,
                  right: AppSpacing.lg,
                  bottom: bottomPadding + AppSpacing.xl,
                  top: AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 2. Refined Arabic Reading Card
                    ref
                        .watch(arabicFontSettingsProvider)
                        .when(
                          data: (fontSettings) => DuaArabicCard(
                            arabicText: DuaL10nHelper.entryArabicText(
                              widget.entry,
                              scriptMode: fontSettings.scriptMode,
                            ),
                            fontSize: fontSettings.effective.fontSize,
                            bold: fontSettings.effective.bold,
                            lineHeight: fontSettings.effective.lineHeight,
                            fontMode: DuaL10nHelper.entryArabicFontMode(
                              widget.entry,
                              fontSettings,
                            ),
                            recommendedCount: recommendedCount,
                            onCompleted: () {
                              addDuaToRoutine(
                                context,
                                ref,
                                widget.entry,
                                markCompleted: true,
                              );
                            },
                            accentColor: accentColor,
                          ),
                          loading: () => const SizedBox.shrink(),
                          error: (error, stack) => const SizedBox.shrink(),
                        ),

                    // 3. Customization Font Bar
                    ref
                        .watch(arabicFontSettingsProvider)
                        .when(
                          data: (fontSettings) => _buildCustomizationBar(
                            tokens,
                            colorScheme,
                            accentColor,
                            fontSettings,
                          ),
                          loading: () => const SizedBox.shrink(),
                          error: (error, stack) => const SizedBox.shrink(),
                        ),
                    const SizedBox(height: AppSpacing.lg),

                    // 4. Meaning sections
                    if (hasMeaning)
                      DuaMeaningSection(
                        title: l10n.meaning,
                        meaning: localizedMeaning,
                        accentColor: accentColor,
                        searchQuery: widget.searchQuery,
                      ),

                    // 5. Transliteration Section
                    if (hasTransliteration &&
                        (ref
                                .watch(arabicFontSettingsProvider)
                                .value
                                ?.showTransliteration ??
                            true))
                      DuaTransliterationSection(
                        title: l10n.transliteration,
                        transliteration: localizedTransliteration,
                        accentColor: accentColor,
                        searchQuery: widget.searchQuery,
                      ),

                    // 6. Source Section
                    if (hasSource)
                      DuaSourceSection(
                        title: l10n.source,
                        source: localizedSource,
                        accentColor: accentColor,
                        searchQuery: widget.searchQuery,
                      ),

                    // 7. Benefit/virtue card
                    if (hasBenefit)
                      DuaNoteCard(
                        title: l10n.note,
                        note: localizedNote,
                        accentColor: accentColor,
                        searchQuery: widget.searchQuery,
                      ),

                    const Divider(),
                    const SizedBox(height: AppSpacing.lg),

                    // 8. Action buttons dock (not in the reader)
                    if (!widget.embedded)
                      DuaDetailActionBar(
                        isFavorite: isFavorite,
                        hasReminder: currentReminder?.isEnabled ?? false,
                        onFavoriteTap: () => ref
                            .read(duaRepositoryProvider)
                            .setFavorite(
                              duaId: widget.entry.id,
                              isFavorite: !isFavorite,
                            ),
                        onReminderTap: () => showDuaReminderSheet(
                          context,
                          widget.entry,
                          currentReminder,
                        ),
                        onAddToRoutineTap: () =>
                            addDuaToRoutine(context, ref, widget.entry),
                        favoriteLabel: isFavorite
                            ? l10n.removeFavorite
                            : l10n.favorite,
                        reminderLabel: l10n.reminder,
                        addToRoutineLabel: l10n.assignToRoutine,
                        accentColor: accentColor,
                      ),

                    const SizedBox(height: AppSpacing.xl),

                    // 9. Personal note field
                    DuaPersonalNoteField(
                      controller: _noteController,
                      titleLabel: l10n.personalNote,
                      hintText: l10n.addPersonalNote,
                      saveLabel: l10n.saveNote,
                      onSave: _savingNote ? () {} : _saveNote,
                      isSaving: _savingNote,
                      accentColor: accentColor,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomizationBar(
    AppThemeTokens tokens,
    ColorScheme colorScheme,
    Color accentColor,
    ArabicFontSettings fontSettings,
  ) {
    final hasIndoPak = DuaL10nHelper.hasIndoPakText(widget.entry);
    final indoPakShown =
        hasIndoPak && fontSettings.scriptMode == ArabicScriptMode.indopak;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasIndoPak)
          Padding(
            padding: const EdgeInsets.only(
              top: AppSpacing.md,
              bottom: AppSpacing.sm,
            ),
            child: SegmentedButton<ArabicScriptMode>(
              segments: [
                ButtonSegment(
                  value: ArabicScriptMode.uthmani,
                  label: Text(
                    DuaL10nHelper.isBangla(context)
                        ? 'উসমানী পাঠ'
                        : 'Uthmani Script',
                  ),
                ),
                ButtonSegment(
                  value: ArabicScriptMode.indopak,
                  label: Text(
                    DuaL10nHelper.isBangla(context)
                        ? 'ইন্দোপাক লিপি'
                        : 'IndoPak Script',
                  ),
                ),
              ],
              selected: {fontSettings.scriptMode},
              onSelectionChanged: (selected) => saveReadingSettings(
                ref,
                fontSettings.copyWith(scriptMode: selected.first),
              ),
            ),
          ),
        Container(
          margin: EdgeInsets.only(top: hasIndoPak ? 4 : AppSpacing.md),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 4,
          ),
          decoration: BoxDecoration(
            color: tokens.cardBackground,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(color: tokens.borderColor),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                    onPressed: () {
                      if (fontSettings.fontSize >
                          ArabicFontSettings.minFontSize) {
                        ref
                            .read(arabicFontSettingsRepositoryProvider)
                            .saveArabicFontSettings(
                              fontSettings.copyWith(
                                fontSize: fontSettings.fontSize - 2,
                              ),
                            );
                      }
                    },
                    color: accentColor,
                    tooltip: DuaL10nHelper.decreaseFontSize(context),
                  ),
                  Text(
                    DuaL10nHelper.isBangla(context)
                        ? AppTimeFormatter.localizeDigits(
                            '${fontSettings.fontSize.toInt()}',
                            'bn',
                          )
                        : '${fontSettings.fontSize.toInt()}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: tokens.textPrimary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline_rounded),
                    onPressed: () {
                      if (fontSettings.fontSize <
                          ArabicFontSettings.maxFontSize) {
                        ref
                            .read(arabicFontSettingsRepositoryProvider)
                            .saveArabicFontSettings(
                              fontSettings.copyWith(
                                fontSize: fontSettings.fontSize + 2,
                              ),
                            );
                      }
                    },
                    color: accentColor,
                    tooltip: DuaL10nHelper.increaseFontSize(context),
                  ),
                ],
              ),
              IconButton(
                tooltip: AppLocalizations.of(context).easyReadingTitle,
                isSelected: fontSettings.easyMode,
                onPressed: () {
                  final on = !fontSettings.easyMode;
                  saveReadingSettings(ref, fontSettings.copyWith(easyMode: on));
                  final l10n = AppLocalizations.of(context);
                  ScaffoldMessenger.of(context)
                    ..clearSnackBars()
                    ..showSnackBar(
                      SnackBar(
                        content: Text(
                          on
                              ? l10n.easyReadingOnSnack
                              : l10n.easyReadingOffSnack,
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                },
                icon: const Icon(Icons.visibility_outlined),
                selectedIcon: const Icon(Icons.visibility_rounded),
                color: accentColor,
              ),
              if (indoPakShown)
                Flexible(
                  child: _IndoPakFontChip(
                    accentColor: accentColor,
                    onTap: () => _showIndoPakFontNote(fontSettings),
                  ),
                )
              else
                Flexible(
                  child: PopupMenuButton<ArabicFontSettings>(
                    onSelected: (settings) {
                      ref
                          .read(arabicFontSettingsRepositoryProvider)
                          .saveArabicFontSettings(settings);
                    },
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    color: tokens.cardBackground,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.font_download_rounded,
                          color: accentColor,
                          size: 18,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            _getFontDisplayName(context, fontSettings),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: accentColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    itemBuilder: (context) {
                      final l10n = AppLocalizations.of(context);
                      return [
                        for (final mode in arabicFontChoices)
                          _buildFontMenuItem(
                            context,
                            fontSettings,
                            mode,
                            arabicFontLabel(l10n, mode),
                          ),
                      ];
                    },
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The font button while IndoPak Quran text is shown: names the one font
/// it uses and opens the explanation.
class _IndoPakFontChip extends StatelessWidget {
  const _IndoPakFontChip({required this.accentColor, required this.onTap});

  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.font_download_rounded, color: accentColor, size: 18),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  l10n.indopakFontShort,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: accentColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              Icon(Icons.info_outline_rounded, color: accentColor, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showDuaDetailSheet(
  BuildContext context,
  DuaEntry entry,
  DuaCategory? category,
  DuaUserState? state,
  ReminderRule? reminder, {
  Color? accentColor,
  String searchQuery = '',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (context) => DuaDetailSheet(
      entry: entry,
      category: category,
      state: state,
      reminder: reminder,
      accentColor: accentColor,
      searchQuery: searchQuery,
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
      title: DuaL10nHelper.entryTitle(context, entry),
      accentColor: context.tokens.dua,
      icon: Icons.notifications_active_outlined,
      reminder: reminder,
    ),
  );
}

Future<void> _addDuaToItsAmal(
  BuildContext context,
  WidgetRef ref,
  TrackerItem amal, {
  required ScaffoldMessengerState messenger,
  required bool markCompleted,
}) async {
  final l10n = AppLocalizations.of(context);
  final trackerRepo = ref.read(trackerRepositoryProvider);
  final isDhikr = amal.section == TrackerSection.dhikr.value;
  void toast(String text) {
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
  }

  if (markCompleted) {
    // A dhikr is counted, not ticked: that happens on its page.
    if (isDhikr) {
      toast(l10n.duaIsDhikrCountThere);
      return;
    }
    await trackerRepo.setDailyAmalCompletion(
      trackerItemId: amal.id,
      date: DateTime.now(),
      isCompleted: true,
    );
    toast(l10n.duaMarkedCompletedToday);
    return;
  }
  final pick = await showRoutineSlotPickerDialog(
    context: context,
    currentKeys: RoutineTimeKey.listFromValue(amal.routineSlot),
  );
  if (pick == null) return;
  await trackerRepo.setItemTimeKeys(trackerItemId: amal.id, keys: pick.keys);
  if (!context.mounted) return;
  final times = ref.read(routineTimesForPickersProvider);
  final names = [
    for (final key in pick.keys) ?routineTimeKeyName(l10n, key, times),
  ].join(', ');
  toast(
    names.isEmpty
        ? l10n.routineSlotRemoved
        : isDhikr
        ? l10n.duaIsDhikrTimesSet(names)
        : l10n.duaIsAmalTimesSet(names),
  );
}

Future<void> addDuaToRoutine(
  BuildContext context,
  WidgetRef ref,
  DuaEntry entry, {
  bool markCompleted = false,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final trackerRepo = ref.read(trackerRepositoryProvider);

  // A dua that is a dhikr or amal the user already has (আজিরনি, আয়াতুল
  // কুরসি): it goes on that item, in as many times as picked, never as a
  // second copy (one amal, one item; 2026-11-20).
  final amal = await ref
      .read(routineAmalSetServiceProvider)
      .amalItemForDua(entry.id);
  if (amal != null) {
    if (!context.mounted) return;
    await _addDuaToItsAmal(
      context,
      ref,
      amal,
      messenger: messenger,
      markCompleted: markCompleted,
    );
    return;
  }

  TrackerItem? existingItem;
  final existingItems = await trackerRepo.getItems(TrackerSection.dailyAmal);
  for (final item in existingItems) {
    if (item.metadataJson != null) {
      try {
        final metadata = jsonDecode(item.metadataJson!);
        if (metadata['source'] == 'dua' && metadata['duaId'] == entry.id) {
          existingItem = item;
          break;
        }
      } catch (_) {}
    }
  }

  RoutineSlotPickResult? slotResult;
  if (!markCompleted) {
    if (!context.mounted) return;
    // Every time the dua is in is shown picked; it may be in several
    // (after Fajr and after Maghrib, 2026-11-18).
    slotResult = await showRoutineSlotPickerDialog(
      context: context,
      currentKeys: RoutineTimeKey.listFromValue(existingItem?.routineSlot),
    );
    if (slotResult == null) return; // User cancelled
  }

  // "Mark completed" has no picker, so it must leave the routines alone.
  final result = slotResult == null
      ? await trackerRepo.addDuaToRoutine(entry, null, updateSlot: false)
      : await trackerRepo.setDuaRoutineTimes(entry, slotResult.keys);

  if (markCompleted) {
    await trackerRepo.setDailyAmalCompletion(
      trackerItemId: result.trackerItemId,
      date: DateTime.now(),
      isCompleted: true,
    );
  }

  if (!context.mounted) {
    return;
  }

  String toastMessage;
  if (markCompleted) {
    toastMessage = l10n.duaMarkedCompletedToday;
  } else if (slotResult != null && slotResult.keys.isNotEmpty) {
    final times = ref.read(routineTimesForPickersProvider);
    toastMessage = l10n.routineSlotAssigned(
      [for (final key in slotResult.keys) ?routineTimeKeyName(l10n, key, times)]
          .join(', '),
    );
  } else if (result.wasCreated) {
    toastMessage = l10n.duaAddedToDailyAmal;
  } else {
    toastMessage = l10n.routineSlotRemoved;
  }

  messenger.clearSnackBars();
  messenger.showSnackBar(
    SnackBar(content: Text(toastMessage), behavior: SnackBarBehavior.floating),
  );
}
