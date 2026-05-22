import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../core/database/app_database.dart';
import '../../../../../../core/database/database_enums.dart';
import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../data/tracker_repository.dart';
import '../../widgets/reading_helpers.dart';
import 'reading_duration_field.dart';
import 'reading_log_actions.dart';
import 'reading_note_field.dart';
import 'reading_progress_fields.dart';

class LogReadingSheet extends ConsumerStatefulWidget {
  const LogReadingSheet({
    required this.date,
    required this.item,
    required this.log,
    super.key,
  });

  final DateTime date;
  final TrackerItem item;
  final ReadingLog? log;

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
    _readingType = readingTypeFromValue(log?.readingType);
    _unit = readingUnitFromValue(log?.unit ?? widget.item.unit);
    _completedController.text = numberText(log?.completedValue ?? 0);
    final target = log?.targetValue ?? widget.item.targetValue;
    if (target != null) {
      _targetController.text = numberText(target);
    }
    _sourceController.text = log?.sourceName ?? '';
    _startController.text = log?.startReference ?? '';
    _endController.text = log?.endReference ?? '';
    if (log?.durationMinutes != null) {
      _durationController.text = log!.durationMinutes.toString();
    }
    _noteController.text = log?.note ?? '';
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
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(widget.item.title),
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

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _saving = true);

    final targetText = _targetController.text.trim();
    final durationText = _durationController.text.trim();

    await ref
        .read(trackerRepositoryProvider)
        .setReadingProgress(
          trackerItemId: widget.item.id,
          date: widget.date,
          readingType: _readingType,
          completedValue: double.parse(_completedController.text.trim()),
          targetValue: targetText.isEmpty ? null : double.tryParse(targetText),
          unit: _unit,
          sourceName: _sourceController.text,
          startReference: _startController.text,
          endReference: _endController.text,
          durationMinutes: durationText.isEmpty
              ? null
              : int.parse(durationText),
          note: _noteController.text,
        );

    if (mounted) {
      Navigator.of(context).pop();
    }
  }
}

Future<void> showReadingLogSheet(
  BuildContext context,
  DateTime date,
  TrackerItem item,
  ReadingLog? log,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (context) => LogReadingSheet(date: date, item: item, log: log),
  );
}
