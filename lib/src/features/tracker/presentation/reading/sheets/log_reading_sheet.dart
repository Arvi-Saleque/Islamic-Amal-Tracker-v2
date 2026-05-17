import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../../../data/tracker_repository.dart';
import '../widgets/reading_helpers.dart';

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
              Row(
                children: [
                  Expanded(
                    child: PremiumNumberField(
                      controller: _completedController,
                      labelText: l10n.completedValue,
                      allowDecimal: true,
                      validator: _requiredNumberValidator(context),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: PremiumNumberField(
                      controller: _targetController,
                      labelText: l10n.targetValue,
                      allowDecimal: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              PremiumDropdownField<ReadingUnit>(
                value: _unit,
                labelText: l10n.readingUnit,
                items: ReadingUnit.values,
                itemLabelBuilder: (unit) => unit.label(l10n),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _unit = value);
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),
              PremiumDropdownField<ReadingType>(
                value: _readingType,
                labelText: l10n.readingType,
                items: ReadingType.values,
                itemLabelBuilder: (type) => type.label(l10n),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _readingType = value);
                  }
                },
              ),
              const SizedBox(height: AppSpacing.md),
              PremiumTextField(
                controller: _sourceController,
                labelText: l10n.sourceName,
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: PremiumTextField(
                      controller: _startController,
                      labelText: l10n.startReference,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: PremiumTextField(
                      controller: _endController,
                      labelText: l10n.endReference,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              PremiumNumberField(
                controller: _durationController,
                labelText: l10n.durationMinutes,
              ),
              const SizedBox(height: AppSpacing.md),
              PremiumTextField(
                controller: _noteController,
                minLines: 2,
                maxLines: 4,
                labelText: l10n.readingNote,
              ),
              const SizedBox(height: AppSpacing.lg),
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
                      onPressed: _saving ? null : _save,
                      child: Text(l10n.save),
                    ),
                  ),
                ],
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
    builder: (context) => LogReadingSheet(date: date, item: item, log: log),
  );
}
