import 'package:flutter/material.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../core/utils/app_number_formatter.dart';
import '../../../data/prayer_time_models.dart';

/// Lets the user add precaution minutes (ihtiyat) to each calculated time,
/// with one-tap presets for the Islamic Foundation Bangladesh timetable and
/// for pure astronomical times.
class PrayerTimeOffsetsSection extends StatelessWidget {
  const PrayerTimeOffsetsSection({
    required this.offsets,
    required this.onChanged,
    super.key,
  });

  final PrayerTimeOffsets offsets;
  final ValueChanged<PrayerTimeOffsets> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final locale = Localizations.localeOf(context).languageCode;

    String prayerLabel(String key) => switch (key) {
      'fajr' => l10n.fajr,
      'sunrise' => l10n.sunrise,
      'dhuhr' => l10n.dhuhr,
      'asr' => l10n.asr,
      'maghrib' => l10n.maghrib,
      'isha' => l10n.isha,
      _ => key,
    };

    String minutesLabel(int value) {
      final signed = value > 0 ? '+$value' : '$value';
      return l10n.prayerOffsetMinutes(
        AppNumberFormatter.localizeDigits(signed, locale),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.prayerTimeOffsetsTitle,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.prayerTimeOffsetsDescription,
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.3,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              ChoiceChip(
                label: Text(l10n.prayerOffsetPresetBangladesh),
                selected: offsets == PrayerTimeOffsets.bangladesh,
                onSelected: (_) => onChanged(PrayerTimeOffsets.bangladesh),
              ),
              ChoiceChip(
                label: Text(l10n.prayerOffsetPresetNone),
                selected: offsets == PrayerTimeOffsets.none,
                onSelected: (_) => onChanged(PrayerTimeOffsets.none),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final key in PrayerTimeOffsets.prayerKeys)
            _OffsetRow(
              label: prayerLabel(key),
              valueLabel: minutesLabel(offsets.valueFor(key)),
              canDecrease: offsets.valueFor(key) > PrayerTimeOffsets.minMinutes,
              canIncrease: offsets.valueFor(key) < PrayerTimeOffsets.maxMinutes,
              decreaseTooltip: l10n.prayerOffsetDecrease,
              increaseTooltip: l10n.prayerOffsetIncrease,
              onDecrease: () =>
                  onChanged(offsets.withValue(key, offsets.valueFor(key) - 1)),
              onIncrease: () =>
                  onChanged(offsets.withValue(key, offsets.valueFor(key) + 1)),
            ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.prayerOffsetSunriseHint,
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

class _OffsetRow extends StatelessWidget {
  const _OffsetRow({
    required this.label,
    required this.valueLabel,
    required this.canDecrease,
    required this.canIncrease,
    required this.decreaseTooltip,
    required this.increaseTooltip,
    required this.onDecrease,
    required this.onIncrease,
  });

  final String label;
  final String valueLabel;
  final bool canDecrease;
  final bool canIncrease;
  final String decreaseTooltip;
  final String increaseTooltip;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Expanded(child: Text(label, style: textTheme.bodyMedium)),
        IconButton(
          tooltip: decreaseTooltip,
          visualDensity: VisualDensity.compact,
          onPressed: canDecrease ? onDecrease : null,
          icon: const Icon(Icons.remove_circle_outline_rounded),
        ),
        SizedBox(
          width: 72,
          child: Text(
            valueLabel,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        IconButton(
          tooltip: increaseTooltip,
          visualDensity: VisualDensity.compact,
          onPressed: canIncrease ? onIncrease : null,
          icon: const Icon(Icons.add_circle_outline_rounded),
        ),
      ],
    );
  }
}
