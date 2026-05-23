import 'package:flutter/material.dart';

import '../../../../../../core/database/database_enums.dart';
import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';
import '../../widgets/reading_helpers.dart';

class ReadingUnitSelector extends StatelessWidget {
  const ReadingUnitSelector({
    required this.unit,
    required this.onUnitChanged,
    super.key,
  });

  final ReadingUnit unit;
  final ValueChanged<ReadingUnit?> onUnitChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PremiumDropdownField<ReadingUnit>(
      value: unit,
      labelText: l10n.readingUnit,
      items: ReadingUnit.values,
      itemLabelBuilder: (u) => u.label(l10n),
      onChanged: onUnitChanged,
    );
  }
}

class ReadingTypeSelector extends StatelessWidget {
  const ReadingTypeSelector({
    required this.readingType,
    required this.onTypeChanged,
    super.key,
  });

  final ReadingType readingType;
  final ValueChanged<ReadingType?> onTypeChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PremiumDropdownField<ReadingType>(
      value: readingType,
      labelText: l10n.readingType,
      items: ReadingType.values,
      itemLabelBuilder: (t) => t.label(l10n),
      onChanged: onTypeChanged,
    );
  }
}
