import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/database/app_database.dart';
import '../../../../../../core/database/database_enums.dart';
import '../../../../../../core/database/routine_time_key.dart';
import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../data/tracker_repository.dart';
import '../../widgets/reading_helpers.dart';
import 'reading_duration_field.dart';
import 'reading_log_actions.dart';
import 'reading_note_field.dart';
import 'reading_progress_fields.dart';
import '../../../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../utils/reading_l10n_helper.dart';

class LogReadingSheet extends ConsumerStatefulWidget {
  const LogReadingSheet({
    required this.date,
    required this.item,
    required this.log,
    required this.category,
    this.routineSlot,
    super.key,
  });

  final DateTime date;
  final TrackerItem item;
  final ReadingLog? log;
  final TrackerCategory? category;
  final RoutineTimeKey? routineSlot;

  @override
  ConsumerState<LogReadingSheet> createState() => _LogReadingSheetState();
}

class _LogReadingSheetState extends ConsumerState<LogReadingSheet> {
  final _formKey = GlobalKey<FormState>();
  final _completedController = TextEditingController();
  final _targetController = TextEditingController();
  final _sourceController = TextEditingController();
  final _startController = TextEditingController();
  final _endController = TextEditingController();
  final _durationController = TextEditingController();
  final _noteController = TextEditingController();
  late ReadingType _readingType;
  late ReadingUnit _unit;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final log = widget.log;
    Map<String, dynamic> metadata = {};
    if (widget.item.metadataJson != null &&
        widget.item.metadataJson!.isNotEmpty) {
      try {
        metadata =
            jsonDecode(widget.item.metadataJson!) as Map<String, dynamic>;
      } catch (_) {}
    }

    _readingType = inferReadingTypeForItem(
      item: widget.item,
      category: widget.category,
      log: log,
    );

    _unit = readingUnitFromValue(log?.unit ?? widget.item.unit);
    _completedController.text = numberText(log?.completedValue ?? 0);
    final customTarget = log?.targetValue;
    if (customTarget != null) {
      _targetController.text = numberText(customTarget);
    }
    _sourceController.text =
        log?.sourceName ?? (metadata['sourceName'] as String? ?? '');
    _startController.text =
        log?.startReference ?? (metadata['startReference'] as String? ?? '');
    _endController.text = log?.endReference ?? '';
    if (log?.durationMinutes != null) {
      _durationController.text = log!.durationMinutes.toString();
    }
    _noteController.text = log?.note ?? (metadata['note'] as String? ?? '');
  }

  @override
  void dispose() {
    _completedController.dispose();
    _targetController.dispose();
    _sourceController.dispose();
    _startController.dispose();
    _endController.dispose();
    _durationController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bottomPadding = MediaQuery.viewInsetsOf(context).bottom;

    final targetHintText = widget.item.targetValue != null
        ? l10n.defaultTargetWithUnit(
            numberText(widget.item.targetValue!),
            _unit.label(l10n),
          )
        : null;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.logReading,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                ReadingL10nHelper.localizeItemTitle(context, widget.item.title),
              ),
              const SizedBox(height: AppSpacing.lg),
              ReadingProgressFields(
                completedController: _completedController,
                targetController: _targetController,
                unit: _unit,
                readingType: _readingType,
                sourceController: _sourceController,
                startController: _startController,
                endController: _endController,
                onUnitChanged: (value) {
                  if (value != null) setState(() => _unit = value);
                },
                onReadingTypeChanged: (value) {
                  if (value != null) setState(() => _readingType = value);
                },
                completedValidator: _requiredNumberValidator(context),
                targetValidator: _optionalNumberValidator(context),
                targetHintText: targetHintText,
              ),
              const SizedBox(height: AppSpacing.md),
              ReadingDurationField(durationController: _durationController),
              const SizedBox(height: AppSpacing.md),
              ReadingNoteField(noteController: _noteController),
              const SizedBox(height: AppSpacing.lg),
              ReadingLogActions(
                saving: _saving,
                onCancel: Navigator.of(context).pop,
                onSave: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }

  FormFieldValidator<String> _requiredNumberValidator(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return (value) {
      final parsed = double.tryParse(value?.trim() ?? '');
      if (parsed == null || parsed < 0) {
        return l10n.completedValueRequired;
      }
      return null;
    };
  }

  FormFieldValidator<String> _optionalNumberValidator(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return (value) {
      final val = value?.trim();
      if (val == null || val.isEmpty) {
        return null;
      }
      final parsed = double.tryParse(val);
      if (parsed == null || parsed < 0) {
        return l10n.targetValueInvalid;
      }
      return null;
    };
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _saving = true);

    final targetText = _targetController.text.trim();
    final durationText = _durationController.text.trim();
    final clearTargetValue = targetText.isEmpty;

    try {
      await ref
          .read(trackerRepositoryProvider)
          .setReadingProgress(
            trackerItemId: widget.item.id,
            date: widget.date,
            readingType: _readingType,
            completedValue: double.parse(_completedController.text.trim()),
            targetValue: clearTargetValue ? null : double.tryParse(targetText),
            clearTargetValue: clearTargetValue,
            unit: _unit,
            sourceName: _sourceController.text,
            startReference: _startController.text,
            endReference: _endController.text,
            durationMinutes: durationText.isEmpty
                ? null
                : int.parse(durationText),
            note: _noteController.text,
            routineSlot: widget.routineSlot,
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
            content: Text(
              AppLocalizations.of(context).commonSomethingWentWrong,
            ),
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

Future<void> showReadingLogSheet(
  BuildContext context,
  DateTime date,
  TrackerItem item,
  ReadingLog? log,
  TrackerCategory? category,
  RoutineTimeKey? routineSlot,
) {
  return showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (context) => LogReadingSheet(
      date: date,
      item: item,
      log: log,
      category: category,
      routineSlot: routineSlot,
    ),
  );
}
