import 'package:flutter/material.dart';

import '../../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';

class ReadingTargetFields extends StatelessWidget {
  const ReadingTargetFields({required this.targetController, super.key});

  final TextEditingController targetController;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PremiumNumberField(
      controller: targetController,
      labelText: l10n.targetValue,
      allowDecimal: true,
      validator: (value) {
        final val = value?.trim();
        if (val == null || val.isEmpty) {
          return Localizations.localeOf(context).languageCode == 'bn'
              ? 'টার্গেট আবশ্যক'
              : 'Target is required';
        }
        final parsed = double.tryParse(val);
        if (parsed == null || parsed <= 0) {
          return l10n.targetValueInvalid;
        }
        return null;
      },
    );
  }
}
