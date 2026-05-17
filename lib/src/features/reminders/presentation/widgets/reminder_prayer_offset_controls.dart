import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';

class ReminderPrayerOffsetControls extends StatelessWidget {
  const ReminderPrayerOffsetControls({
    required this.offsetMinutes,
    required this.accentColor,
    required this.onOffsetChanged,
    super.key,
  });

  final int offsetMinutes;
  final Color accentColor;
  final ValueChanged<int> onOffsetChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.offsetMinutes(offsetMinutes),
                style: textTheme.titleSmall?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        Slider(
          value: offsetMinutes.toDouble(),
          min: 0,
          max: 60,
          divisions: 12,
          label: l10n.offsetMinutes(offsetMinutes),
          activeColor: accentColor,
          onChanged: (value) => onOffsetChanged(value.round()),
        ),
      ],
    );
  }
}
