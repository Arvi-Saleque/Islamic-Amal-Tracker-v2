import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../controllers/reminder_form_controller.dart';
import 'reminder_prayer_offset_controls.dart';

class PrayerRelativeReminderSection extends StatelessWidget {
  const PrayerRelativeReminderSection({
    required this.prayerKeys,
    required this.anchorPrayer,
    required this.offsetMinutes,
    required this.accentColor,
    required this.onAnchorChanged,
    required this.onOffsetChanged,
    super.key,
  });

  final List<String> prayerKeys;
  final String anchorPrayer;
  final int offsetMinutes;
  final Color accentColor;
  final ValueChanged<String> onAnchorChanged;
  final ValueChanged<int> onOffsetChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.prayerAnchor,
          style: textTheme.titleSmall?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final key in prayerKeys)
              PremiumCategoryChip(
                label: reminderPrayerChipLabel(context, key),
                selected: anchorPrayer == key,
                accent: accentColor,
                onSelected: (_) => onAnchorChanged(key),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        ReminderPrayerOffsetControls(
          offsetMinutes: offsetMinutes,
          accentColor: accentColor,
          onOffsetChanged: onOffsetChanged,
        ),
      ],
    );
  }
}
