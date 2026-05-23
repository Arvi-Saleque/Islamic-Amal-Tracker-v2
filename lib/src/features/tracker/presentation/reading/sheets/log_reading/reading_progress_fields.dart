import 'package:flutter/material.dart';

import '../../../../../../core/database/database_enums.dart';
import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';
import '../../widgets/reading_helpers.dart';

class ReadingProgressFields extends StatelessWidget {
  const ReadingProgressFields({
    required this.completedController,
    required this.targetController,
    required this.unit,
    required this.readingType,
    required this.sourceController,
    required this.startController,
    required this.endController,
    required this.onUnitChanged,
    required this.onReadingTypeChanged,
    required this.completedValidator,
    this.targetValidator,
    this.targetHintText,
    super.key,
  });

  final TextEditingController completedController;
  final TextEditingController targetController;
  final ReadingUnit unit;
  final ReadingType readingType;
  final TextEditingController sourceController;
  final TextEditingController startController;
  final TextEditingController endController;
  final ValueChanged<ReadingUnit?> onUnitChanged;
  final ValueChanged<ReadingType?> onReadingTypeChanged;
  final FormFieldValidator<String> completedValidator;
  final FormFieldValidator<String>? targetValidator;
  final String? targetHintText;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: PremiumNumberField(
                controller: completedController,
                labelText: l10n.completedValue,
                allowDecimal: true,
                validator: completedValidator,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: PremiumNumberField(
                controller: targetController,
                labelText: l10n.targetValue,
                hintText: targetHintText,
                allowDecimal: true,
                validator: targetValidator,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        PremiumDropdownField<ReadingUnit>(
          value: unit,
          labelText: l10n.readingUnit,
          items: ReadingUnit.values,
          itemLabelBuilder: (u) => u.label(l10n),
          onChanged: onUnitChanged,
        ),
        const SizedBox(height: AppSpacing.md),
        PremiumDropdownField<ReadingType>(
          value: readingType,
          labelText: l10n.readingType,
          items: ReadingType.values,
          itemLabelBuilder: (type) => type.label(l10n),
          onChanged: onReadingTypeChanged,
        ),
        const SizedBox(height: AppSpacing.md),
        PremiumTextField(
          controller: sourceController,
          labelText: l10n.sourceName,
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: PremiumTextField(
                controller: startController,
                labelText: l10n.startReference,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: PremiumTextField(
                controller: endController,
                labelText: l10n.endReference,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
