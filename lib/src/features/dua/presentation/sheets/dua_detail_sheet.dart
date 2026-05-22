import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../reminders/presentation/reminder_sheet.dart';
import '../../../tracker/data/tracker_repository.dart';
import '../../data/dua_repository.dart';
import '../../utils/dua_l10n_helper.dart';
import '../providers/selected_dua_filter_controller.dart';
import '../widgets/dua_category_filters.dart'; // for duaIconForKey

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
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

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

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Top handle and header (Fixed at top)
          _buildHeader(
            context,
            isFavorite,
            currentReminder,
            l10n,
            textTheme,
            colorScheme,
            tokens,
          ),

          // Scrollable Content
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                left: AppSpacing.lg,
                right: AppSpacing.lg,
                bottom: bottomPadding + AppSpacing.xl,
                top: AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 2. Arabic reading card
                  _buildArabicCard(context, textTheme, tokens),
                  const SizedBox(height: AppSpacing.xl),

                  // 3. Meaning section
                  if (hasBangla) ...[
                    _buildSectionTitle(l10n.banglaMeaning, textTheme, tokens),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      widget.entry.banglaMeaning!,
                      style: textTheme.bodyLarge?.copyWith(
                        color: colorScheme.onSurface,
                        height: AppLineHeights.relaxed,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                  if (hasEnglish) ...[
                    _buildSectionTitle(l10n.meaning, textTheme, tokens),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      widget.entry.englishMeaning,
                      style: textTheme.bodyLarge?.copyWith(
                        color: colorScheme.onSurface,
                        height: AppLineHeights.relaxed,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],

                  // 4. Pronunciation/transliteration
                  if (hasTransliteration) ...[
                    _buildSectionTitle(l10n.transliteration, textTheme, tokens),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      widget.entry.transliteration!,
                      style: textTheme.bodyLarge?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: AppLineHeights.relaxed,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],

                  // 5. Source section
                  if (hasSource) ...[
                    _buildSectionTitle(l10n.source, textTheme, tokens),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      widget.entry.sourceReference,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],

                  // 6. Benefit/when-to-read section
                  if (hasBenefit) ...[
                    _buildSectionTitle(l10n.note, textTheme, tokens),
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: tokens.primaryAccent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppSpacing.md),
                        border: Border.all(
                          color: tokens.primaryAccent.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.lightbulb_outline_rounded,
                            color: tokens.primaryAccent,
                            size: AppIconSizes.md,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              widget.entry.benefitNote!,
                              style: textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurface,
                                height: AppLineHeights.normal,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],

                  const Divider(),
                  const SizedBox(height: AppSpacing.lg),

                  // 7. Action dock
                  _buildActionDock(
                    context,
                    isFavorite,
                    currentReminder,
                    l10n,
                    tokens,
                  ),

                  const SizedBox(height: AppSpacing.xl),

                  // 8. Personal note editor
                  _buildSectionTitle(l10n.personalNote, textTheme, tokens),
                  const SizedBox(height: AppSpacing.sm),
                  PremiumTextField(
                    controller: _noteController,
                    minLines: 2,
                    maxLines: 4,
                    hintText: l10n.addPersonalNote,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.tonal(
                      onPressed: _savingNote ? null : _saveNote,
                      style: FilledButton.styleFrom(
                        backgroundColor: tokens.dua.withValues(alpha: 0.1),
                        foregroundColor: tokens.dua,
                      ),
                      child: _savingNote
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.saveNote),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(
    String title,
    TextTheme textTheme,
    AppThemeTokens tokens,
  ) {
    return Text(
      title,
      style: textTheme.titleSmall?.copyWith(
        color: tokens.dua,
        fontWeight: FontWeight.w900,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    bool isFavorite,
    ReminderRule? currentReminder,
    AppLocalizations l10n,
    TextTheme textTheme,
    ColorScheme colorScheme,
    AppThemeTokens tokens,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(
          bottom: BorderSide(
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          ),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            decoration: BoxDecoration(
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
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
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.category?.name ?? l10n.dua,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.dua,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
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
              IconButton(
                tooltip: l10n.reminder,
                onPressed: () => showDuaReminderSheet(
                  context,
                  widget.entry,
                  currentReminder,
                ),
                icon: Icon(
                  currentReminder?.isEnabled ?? false
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_none_rounded,
                  color: tokens.dua,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildArabicCard(
    BuildContext context,
    TextTheme textTheme,
    AppThemeTokens tokens,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: tokens.dua.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSpacing.md),
        border: Border.all(color: tokens.dua.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox.shrink(),
              IconButton(
                onPressed: () {
                  Clipboard.setData(
                    ClipboardData(text: widget.entry.arabicText),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(DuaL10nHelper.copied(context))),
                  );
                },
                icon: Icon(
                  Icons.copy_rounded,
                  size: AppIconSizes.sm,
                  color: tokens.dua,
                ),
                visualDensity: VisualDensity.compact,
                tooltip: DuaL10nHelper.copyArabic(context),
              ),
            ],
          ),
          Text(
            widget.entry.arabicText,
            textAlign: TextAlign.right,
            textDirection: TextDirection.rtl,
            style: textTheme.headlineMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w700,
              height: 1.8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionDock(
    BuildContext context,
    bool isFavorite,
    ReminderRule? currentReminder,
    AppLocalizations l10n,
    AppThemeTokens tokens,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => ref
                    .read(duaRepositoryProvider)
                    .setFavorite(
                      duaId: widget.entry.id,
                      isFavorite: !isFavorite,
                    ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  side: BorderSide(color: tokens.dua.withValues(alpha: 0.5)),
                  foregroundColor: tokens.dua,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.md),
                  ),
                ),
                icon: Icon(
                  isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                ),
                label: Text(
                  isFavorite ? l10n.removeFavorite : l10n.favorite,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => showDuaReminderSheet(
                  context,
                  widget.entry,
                  currentReminder,
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  side: BorderSide(color: tokens.dua.withValues(alpha: 0.5)),
                  foregroundColor: tokens.dua,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.md),
                  ),
                ),
                icon: Icon(
                  currentReminder?.isEnabled ?? false
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_none_rounded,
                ),
                label: Text(
                  l10n.reminder,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        FilledButton.icon(
          onPressed: () => addDuaToDailyAmal(context, ref, widget.entry),
          style: FilledButton.styleFrom(
            backgroundColor: tokens.dua,
            foregroundColor: colorScheme.onPrimary,
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.md),
            ),
          ),
          icon: const Icon(Icons.playlist_add_check_rounded),
          label: Text(
            l10n.addDuaToDailyAmal,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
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
