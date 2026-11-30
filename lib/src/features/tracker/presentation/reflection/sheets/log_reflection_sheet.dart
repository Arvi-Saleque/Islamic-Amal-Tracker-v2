import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../../../data/tracker_repository.dart';
import '../utils/reflection_note_helper.dart';
import '../utils/gratitude_note_helper.dart';
import '../widgets/status_pill.dart';
import '../../../../../shared/widgets/layout/app_bottom_sheet.dart';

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

  // Gratitude-specific controllers
  final _expressedController = TextEditingController();
  final _realizationController = TextEditingController();

  late GunahStatus _status;
  bool _saving = false;
  bool _showOptionalDetails = false;

  bool get _isGratitude {
    if (widget.item.metadataJson == null) return false;
    try {
      final meta =
          jsonDecode(widget.item.metadataJson!) as Map<String, dynamic>;
      return meta['reflectionMode'] == ReflectionMode.gratitude.value;
    } catch (_) {
      return false;
    }
  }

  @override
  void initState() {
    super.initState();
    final log = widget.log;
    _status = reflectionStatusFromValue(log?.status);
    if (log?.resistanceCount != null) {
      _resistanceController.text = log!.resistanceCount.toString();
    }

    if (_isGratitude) {
      final parsedNote = GratitudeNoteHelper.parseNote(log?.note);
      _noteController.text = (parsedNote['privateNote'] as String?) ?? '';
      _expressedController.text = (parsedNote['expressed'] as String?) ?? '';
      _realizationController.text = (parsedNote['reflection'] as String?) ?? '';
    } else {
      final parsedNote = ReflectionNoteHelper.parseNote(log?.note);
      _triggerController.text = (parsedNote['trigger'] as String?) ?? '';
      _responseController.text = (parsedNote['response'] as String?) ?? '';
      _repentanceController.text = (parsedNote['repentance'] as String?) ?? '';
      _nextPlanController.text = (parsedNote['nextPlan'] as String?) ?? '';
      _noteController.text = (parsedNote['privateNote'] as String?) ?? '';
    }
  }

  @override
  void dispose() {
    _resistanceController.dispose();
    _triggerController.dispose();
    _responseController.dispose();
    _repentanceController.dispose();
    _nextPlanController.dispose();
    _noteController.dispose();
    _expressedController.dispose();
    _realizationController.dispose();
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
                        _isGratitude ? l10n.logGratitude : l10n.logReflection,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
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

            if (_isGratitude) ...[
              // ── Gratitude Form Fields ──────────────────────────────────
              PremiumTextField(
                controller: _noteController,
                labelText: l10n.whatGratefulFor,
                hintText: l10n.gratitudeNoteHint,
                minLines: 2,
                maxLines: 5,
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () => setState(
                      () => _showOptionalDetails = !_showOptionalDetails,
                    ),
                    icon: Icon(
                      _showOptionalDetails
                          ? Icons.expand_less
                          : Icons.expand_more,
                      color: tokens.reflectionAccent,
                    ),
                    label: Text(
                      _showOptionalDetails ? l10n.close : l10n.moreOptions,
                      style: TextStyle(color: tokens.reflectionAccent),
                    ),
                  ),
                ],
              ),
              if (_showOptionalDetails) ...[
                const SizedBox(height: AppSpacing.md),
                PremiumTextField(
                  controller: _expressedController,
                  labelText: l10n.howExpressedGratitude,
                  hintText: l10n.howExpressedHint,
                  minLines: 1,
                  maxLines: 3,
                ),
                const SizedBox(height: AppSpacing.md),
                PremiumTextField(
                  controller: _realizationController,
                  labelText: l10n.blessingsRealized,
                  hintText: l10n.blessingsRealizedHint,
                  minLines: 1,
                  maxLines: 3,
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
            ] else ...[
              // ── Struggles Form Fields ──────────────────────────────────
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

              PremiumNumberField(
                controller: _resistanceController,
                labelText: l10n.resistanceCount,
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () => setState(
                      () => _showOptionalDetails = !_showOptionalDetails,
                    ),
                    icon: Icon(
                      _showOptionalDetails
                          ? Icons.expand_less
                          : Icons.expand_more,
                      color: tokens.reflectionAccent,
                    ),
                    label: Text(
                      _showOptionalDetails ? l10n.close : l10n.moreOptions,
                      style: TextStyle(color: tokens.reflectionAccent),
                    ),
                  ),
                ],
              ),
              if (_showOptionalDetails) ...[
                const SizedBox(height: AppSpacing.md),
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

                PremiumTextField(
                  controller: _noteController,
                  minLines: 2,
                  maxLines: 5,
                  labelText: l10n.additionalPrivateNote,
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
            ],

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
    if (_saving) {
      return;
    }

    final l10n = AppLocalizations.of(context);

    if (_isGratitude) {
      if (_noteController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.reflectionNameRequired),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
        return;
      }
    } else {
      if (_status == GunahStatus.notMarked) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.reflectionStatusRequired),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
        return;
      }
    }

    setState(() => _saving = true);

    final String? encodedNote;
    if (_isGratitude) {
      encodedNote = GratitudeNoteHelper.encodeNote(
        privateNote: _noteController.text,
        expressed: _expressedController.text,
        reflection: _realizationController.text,
      );
    } else {
      encodedNote = ReflectionNoteHelper.encodeNote(
        trigger: _triggerController.text,
        response: _responseController.text,
        repentance: _repentanceController.text,
        nextPlan: _nextPlanController.text,
        privateNote: _noteController.text,
      );
    }

    final resistanceText = _resistanceController.text.trim();

    try {
      await ref
          .read(trackerRepositoryProvider)
          .setGunahReflection(
            trackerItemId: widget.item.id,
            date: widget.date,
            status: _isGratitude ? GunahStatus.cleanDay : _status,
            resistanceCount: _isGratitude || resistanceText.isEmpty
                ? null
                : int.parse(resistanceText),
            note: encodedNote,
          );

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(l10n.commonSomethingWentWrong),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }
}

Future<void> showReflectionLogSheet(
  BuildContext context,
  DateTime date,
  TrackerItem item,
  GunahLog? log,
) {
  return showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (context) => LogReflectionSheet(date: date, item: item, log: log),
  );
}
