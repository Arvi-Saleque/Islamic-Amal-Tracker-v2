import 'package:flutter/material.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../core/utils/prayer_settings_localizer.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../../../data/prayer_time_models.dart';

class PrayerCalculationMethodSection extends StatelessWidget {
  const PrayerCalculationMethodSection({
    required this.method,
    required this.madhab,
    required this.highLatitudeRule,
    required this.onMethodChanged,
    required this.onMadhabChanged,
    required this.onHighLatitudeRuleChanged,
    super.key,
  });

  final PrayerCalculationMethod method;
  final PrayerMadhab madhab;
  final HighLatitudeRule highLatitudeRule;
  final ValueChanged<PrayerCalculationMethod> onMethodChanged;
  final ValueChanged<PrayerMadhab> onMadhabChanged;
  final ValueChanged<HighLatitudeRule> onHighLatitudeRuleChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Column(
      children: [
        PremiumDropdownField<PrayerCalculationMethod>(
          value: method,
          labelText: l10n.calculationMethod,
          items: PrayerCalculationMethod.values,
          itemLabelBuilder: (method) =>
              PrayerSettingsLocalizer.methodLabel(context, method),
          onChanged: (value) {
            if (value != null) {
              onMethodChanged(value);
            }
          },
        ),
        const SizedBox(height: AppSpacing.md),
        PremiumDropdownField<PrayerMadhab>(
          value: madhab,
          labelText: l10n.asrRule,
          items: PrayerMadhab.values,
          itemLabelBuilder: (madhab) =>
              PrayerSettingsLocalizer.madhabLabel(context, madhab),
          onChanged: (value) {
            if (value != null) {
              onMadhabChanged(value);
            }
          },
        ),
        const SizedBox(height: AppSpacing.md),
        PremiumDropdownField<HighLatitudeRule>(
          value: highLatitudeRule,
          labelText: l10n.highLatitudeRule,
          items: HighLatitudeRule.values,
          itemLabelBuilder: (rule) =>
              PrayerSettingsLocalizer.highLatitudeRuleLabel(context, rule),
          onChanged: (value) {
            if (value != null) {
              onHighLatitudeRuleChanged(value);
            }
          },
        ),
      ],
    );
  }
}
