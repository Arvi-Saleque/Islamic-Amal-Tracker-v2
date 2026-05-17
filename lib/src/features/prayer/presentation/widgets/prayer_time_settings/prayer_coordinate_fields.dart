import 'package:flutter/material.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';

class PrayerCoordinateFields extends StatelessWidget {
  const PrayerCoordinateFields({
    required this.latitudeController,
    required this.longitudeController,
    required this.coordinateValidator,
    super.key,
  });

  final TextEditingController latitudeController;
  final TextEditingController longitudeController;
  final String? Function(
    String? value, {
    required double min,
    required double max,
    required String message,
  })
  coordinateValidator;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Row(
      children: [
        Expanded(
          child: PremiumTextField(
            controller: latitudeController,
            labelText: l10n.latitude,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            textInputAction: TextInputAction.next,
            validator: (value) => coordinateValidator(
              value,
              min: -90,
              max: 90,
              message: l10n.latitudeInvalid,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: PremiumTextField(
            controller: longitudeController,
            labelText: l10n.longitude,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            textInputAction: TextInputAction.next,
            validator: (value) => coordinateValidator(
              value,
              min: -180,
              max: 180,
              message: l10n.longitudeInvalid,
            ),
          ),
        ),
      ],
    );
  }
}
