import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../reminders/presentation/reminder_sheet.dart';
import '../../../tracker/data/tracker_repository.dart';
import '../../data/dua_repository.dart';
import '../../utils/dua_l10n_helper.dart';
import '../providers/selected_dua_filter_controller.dart';
import '../../utils/dua_search_helper.dart';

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

/// Dynamically determines the accent color of a Dua based on its matched Virtual Filter/Book.
Color getDuaAccentColor(
  BuildContext context,
  DuaEntry entry,
  String categoryName,
) {
  final tokens = context.tokens;
  if (DuaSearchHelper.matchesVirtualFilter(
    entry: entry,
    categoryName: categoryName,
    virtualFilterId: '__collection_morning_evening__',
  )) {
    return tokens.warning;
  }
  if (DuaSearchHelper.matchesVirtualFilter(
    entry: entry,
    categoryName: categoryName,
    virtualFilterId: '__collection_ahmadullah__',
  )) {
    return tokens.primaryAccent;
  }
  if (DuaSearchHelper.matchesVirtualFilter(
    entry: entry,
    categoryName: categoryName,
    virtualFilterId: '__collection_protection__',
  )) {
    return tokens.successColor;
  }
  if (DuaSearchHelper.matchesVirtualFilter(
    entry: entry,
    categoryName: categoryName,
    virtualFilterId: '__collection_forgiveness__',
  )) {
    return tokens.warning;
  }
  if (DuaSearchHelper.matchesVirtualFilter(
    entry: entry,
    categoryName: categoryName,
    virtualFilterId: '__collection_quranic__',
  )) {
    return tokens.dua;
  }
  if (DuaSearchHelper.matchesVirtualFilter(
    entry: entry,
    categoryName: categoryName,
    virtualFilterId: '__collection_hisnul_muslim__',
  )) {
    return tokens.primaryAccent;
  }
  if (DuaSearchHelper.matchesVirtualFilter(
    entry: entry,
    categoryName: categoryName,
    virtualFilterId: '__collection_life_moments__',
  )) {
    return tokens.dhikr;
  }
  if (DuaSearchHelper.matchesVirtualFilter(
    entry: entry,
    categoryName: categoryName,
    virtualFilterId: '__collection_other_authors__',
  )) {
    return tokens.mutedAccent;
  }
  return tokens.dua;
}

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

  // Customization font states
  double _arabicFontSize = 26.0;
  bool _isIndopak = false;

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

    final hasBangla =
        widget.entry.banglaMeaning != null &&
        widget.entry.banglaMeaning!.isNotEmpty;
    final hasEnglish = widget.entry.englishMeaning.isNotEmpty;
    final hasTransliteration =
        widget.entry.transliteration != null &&
        widget.entry.transliteration!.isNotEmpty;
    final hasBenefit =
        widget.entry.benefitNote != null &&
        widget.entry.benefitNote!.isNotEmpty;
    final hasSource = widget.entry.sourceReference.isNotEmpty;

    final recommendedCount = getRecommendedCount(widget.entry.id);
    final categoryName = widget.category != null
        ? DuaL10nHelper.categoryNameById(
            context,
            widget.category!.id,
            widget.category!.name,
          )
        : l10n.dua;

    final accentColor = getDuaAccentColor(context, widget.entry, categoryName);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
      ),
      decoration: BoxDecoration(
        color: tokens.pageBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Refined Top Header Card
            DuaDetailHeader(
              title: widget.entry.title,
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
            ),

            // Scrollable Content
            Flexible(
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
                    DuaArabicCard(
                      arabicText: widget.entry.arabicText,
                      fontSize: _arabicFontSize,
                      isIndopak: _isIndopak,
                      recommendedCount: recommendedCount,
                      onCompleted: () {
                        addDuaToDailyAmal(
                          context,
                          ref,
                          widget.entry,
                          markCompleted: true,
                        );
                      },
                      accentColor: accentColor,
                    ),

                    // 3. Customization Font Bar
                    _buildCustomizationBar(tokens, colorScheme, accentColor),
                    const SizedBox(height: AppSpacing.lg),

                    // 4. Meaning sections
                    if (hasBangla)
                      DuaMeaningSection(
                        title: l10n.banglaMeaning,
                        meaning: widget.entry.banglaMeaning!,
                        accentColor: accentColor,
                      ),
                    if (hasEnglish)
                      DuaMeaningSection(
                        title: l10n.meaning,
                        meaning: widget.entry.englishMeaning,
                        accentColor: accentColor,
                      ),

                    // 5. Transliteration Section
                    if (hasTransliteration)
                      DuaTransliterationSection(
                        title: l10n.transliteration,
                        transliteration: widget.entry.transliteration!,
                        accentColor: accentColor,
                      ),

                    // 6. Source Section
                    if (hasSource)
                      DuaSourceSection(
                        title: l10n.source,
                        source: widget.entry.sourceReference,
                        accentColor: accentColor,
                      ),

                    // 7. Benefit/virtue card
                    if (hasBenefit)
                      DuaNoteCard(
                        title: l10n.note,
                        note: widget.entry.benefitNote!,
                        accentColor: accentColor,
                      ),

                    const Divider(),
                    const SizedBox(height: AppSpacing.lg),

                    // 8. Action buttons dock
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
                      onAddToDailyAmalTap: () =>
                          addDuaToDailyAmal(context, ref, widget.entry),
                      favoriteLabel: isFavorite
                          ? l10n.removeFavorite
                          : l10n.favorite,
                      reminderLabel: l10n.reminder,
                      addToDailyAmalLabel: l10n.addDuaToDailyAmal,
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
  ) {
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.md),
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
                  if (_arabicFontSize > 18) {
                    setState(() => _arabicFontSize -= 2);
                  }
                },
                color: accentColor,
                tooltip: DuaL10nHelper.decreaseFontSize(context),
              ),
              Text(
                '${_arabicFontSize.toInt()}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: tokens.textPrimary,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline_rounded),
                onPressed: () {
                  if (_arabicFontSize < 40) {
                    setState(() => _arabicFontSize += 2);
                  }
                },
                color: accentColor,
                tooltip: DuaL10nHelper.increaseFontSize(context),
              ),
            ],
          ),
          TextButton.icon(
            onPressed: () {
              setState(() => _isIndopak = !_isIndopak);
            },
            icon: Icon(
              _isIndopak
                  ? Icons.text_fields_rounded
                  : Icons.font_download_rounded,
              color: accentColor,
              size: 18,
            ),
            label: Text(
              _isIndopak
                  ? DuaL10nHelper.indoPak(context)
                  : DuaL10nHelper.uthmani(context),
              style: TextStyle(color: accentColor, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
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
  DuaEntry entry, {
  bool markCompleted = false,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final trackerRepo = ref.read(trackerRepositoryProvider);
  final result = await trackerRepo.addDuaToDailyAmal(entry);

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
