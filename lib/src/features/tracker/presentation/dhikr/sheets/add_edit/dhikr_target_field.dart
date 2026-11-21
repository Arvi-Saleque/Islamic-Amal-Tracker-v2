import 'package:flutter/material.dart';

import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';

class DhikrTargetField extends StatelessWidget {
  const DhikrTargetField({
    required this.targetController,
    required this.validator,
    this.labelText,
    super.key,
  });

  final TextEditingController targetController;
  final FormFieldValidator<String> validator;

  /// "প্রতিবার কতবার" / "দিনে কতবার" (default: the target count).
  final String? labelText;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PremiumNumberField(
      controller: targetController,
      labelText: labelText ?? l10n.optionalTarget,
      validator: validator,
    );
  }
}
