import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../../../data/tracker_repository.dart';
import '../utils/reflection_note_helper.dart';
import '../widgets/status_pill.dart';

class LogReflectionSheet extends ConsumerStatefulWidget {
  const LogReflectionSheet({
    required this.date,
    required this.item,
    required this.log,
    super.key,
  });

  final DateTime date;
  final TrackerItem item;
  final GunahLog? log;

  @override
  ConsumerState<LogReflectionSheet> createState() => _LogReflectionSheetState();
}

class _LogReflectionSheetState extends ConsumerState<LogReflectionSheet> {
  final _resistanceController = TextEditingController();

  final _triggerController = TextEditingController();
  final _responseController = TextEditingController();
  final _repentanceController = TextEditingController();
  final _nextPlanController = TextEditingController();
  final _noteController = TextEditingController();

  late GunahStatus _status;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final log = widget.log;
    _status = reflectionStatusFromValue(log?.status);
    if (log?.resistanceCount != null) {
      _resistanceController.text = log!.resistanceCount.toString();
    }

    final parsedNote = ReflectionNoteHelper.parseNote(log?.note);
    _triggerController.text = (parsedNote['trigger'] as String?) ?? '';
    _responseController.text = (parsedNote['response'] as String?) ?? '';
    _repentanceController.text = (parsedNote['repentance'] as String?) ?? '';
    _nextPlanController.text = (parsedNote['nextPlan'] as String?) ?? '';
    _noteController.text = (parsedNote['privateNote'] as String?) ?? '';
  }

  @override
  void dispose() {
    _resistanceController.dispose();
    _triggerController.dispose();
    _responseController.dispose();
    _repentanceController.dispose();
    _nextPlanController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final bottomPadding = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────────────────────
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: tokens.reflectionAccent.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: tokens.reflectionAccent.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Icon(
                    Icons.edit_note_rounded,
                    color: tokens.reflectionAccent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.logReflection,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        widget.item.title,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.privateReflectionHint,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // ── 1. Status ───────────────────────────────────────────────
            PremiumDropdownField<GunahStatus>(
              value: _status,
              labelText: l10n.reflectionStatus,
              items: GunahStatus.values,
              itemLabelBuilder: (status) => status.label(l10n),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _status = value);
                }
              },
            ),
            const SizedBox(height: AppSpacing.md),

            // ── 2. Resistance count ─────────────────────────────────────
            PremiumNumberField(
              controller: _resistanceController,
              labelText: l10n.resistanceCount,
            ),
            const SizedBox(height: AppSpacing.xl),

            // ── 3. Guided reflection prompts ─────────────────────────────
            Row(
              children: [
                Icon(
                  Icons.psychology_alt_rounded,
                  color: tokens.reflectionAccent,
                  size: 16,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Divider(
                    color: tokens.reflectionAccent.withValues(alpha: 0.2),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            PremiumTextField(
              controller: _triggerController,
              textInputAction: TextInputAction.next,
              labelText: l10n.reflectionTrigger,
              hintText: l10n.reflectionTriggerHint,
              minLines: 1,
              maxLines: 3,
            ),
            const SizedBox(height: AppSpacing.md),

            PremiumTextField(
              controller: _responseController,
              textInputAction: TextInputAction.next,
              labelText: l10n.reflectionResponse,
              hintText: l10n.reflectionResponseHint,
              minLines: 1,
              maxLines: 3,
            ),
            const SizedBox(height: AppSpacing.md),

            PremiumTextField(
              controller: _repentanceController,
              textInputAction: TextInputAction.next,
              labelText: l10n.reflectionRepentance,
              hintText: l10n.reflectionRepentanceHint,
              minLines: 1,
              maxLines: 3,
            ),
            const SizedBox(height: AppSpacing.md),

            PremiumTextField(
              controller: _nextPlanController,
              textInputAction: TextInputAction.next,
              labelText: l10n.reflectionNextPlan,
              hintText: l10n.reflectionNextPlanHint,
              minLines: 1,
              maxLines: 3,
            ),
            const SizedBox(height: AppSpacing.xl),

            // ── 4. Private note ──────────────────────────────────────────
            PremiumTextField(
              controller: _noteController,
              minLines: 2,
              maxLines: 5,
              labelText: l10n.additionalPrivateNote,
            ),
            const SizedBox(height: AppSpacing.lg),

            // ── 5. Save actions ──────────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : Navigator.of(context).pop,
                    child: Text(l10n.cancel),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: tokens.reflectionAccent,
                    ),
                    onPressed: _saving ? null : _save,
                    child: Text(l10n.save),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_status == GunahStatus.notMarked) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.reflectionStatusRequired),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }

    setState(() => _saving = true);

    final resistanceText = _resistanceController.text.trim();

    final encodedNote = ReflectionNoteHelper.encodeNote(
      trigger: _triggerController.text,
      response: _responseController.text,
      repentance: _repentanceController.text,
      nextPlan: _nextPlanController.text,
      privateNote: _noteController.text,
    );

    await ref
        .read(trackerRepositoryProvider)
        .setGunahReflection(
          trackerItemId: widget.item.id,
          date: widget.date,
          status: _status,
          resistanceCount: resistanceText.isEmpty
              ? null
              : int.parse(resistanceText),
          note: encodedNote,
        );

    if (mounted) {
      Navigator.of(context).pop();
    }
  }
}

Future<void> showReflectionLogSheet(
  BuildContext context,
  DateTime date,
  TrackerItem item,
  GunahLog? log,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (context) => LogReflectionSheet(date: date, item: item, log: log),
  );
}
