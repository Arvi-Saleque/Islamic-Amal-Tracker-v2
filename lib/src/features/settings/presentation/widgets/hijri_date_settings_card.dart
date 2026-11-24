import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_date_formatter.dart';
import '../../../../core/utils/hijri_calendar.dart';
import '../../../../shared/providers/hijri_offset_provider.dart';
import '../../data/settings_repository.dart';
import 'settings_section_card.dart';

/// Today's Hijri date with a one-day-back / one-day-forward adjustment, for
/// users whose local moon sighting differs from the automatic offset.
class HijriDateSettingsCard extends ConsumerWidget {
  const HijriDateSettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final isBangla = l10n.localeName == 'bn';

    final civilDay = ref.watch(hijriCivilDayProvider);
    final offset = ref.watch(hijriOffsetProvider);
    final adjustment = ref.watch(hijriAdjustmentProvider).value ?? 0;
    final (year, month, day) = AppDateFormatter.gregorianToHijri(
      civilDay,
      offsetDays: offset,
    );
    final monthName = (isBangla
        ? AppDateFormatter.hijriMonthNamesBengali
        : AppDateFormatter.hijriMonthNamesEnglish)[month - 1];
    final dateText = isBangla
        ? '${AppDateFormatter.toBengaliDigits(day)} $monthName '
              '${AppDateFormatter.toBengaliDigits(year)}'
        : '$day $monthName $year';

    final adjustmentText = switch (adjustment) {
      -2 => l10n.hijriAdjustMinus2,
      -1 => l10n.hijriAdjustMinus1,
      1 => l10n.hijriAdjustPlus1,
      2 => l10n.hijriAdjustPlus2,
      _ => l10n.hijriAdjustAuto,
    };

    Future<void> save(int next) {
      return ref
          .read(settingsRepositoryProvider)
          .setSettingValue(HijriCalendar.adjustmentSettingKey, '$next');
    }

    return SettingsSectionCard(
      title: l10n.hijriAdjustTitle,
      description: l10n.hijriAdjustDescription,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: colorScheme.onSurface.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(tokens.cardRadius - 2),
              border: Border.all(
                color: tokens.borderColor.withValues(alpha: 0.6),
              ),
            ),
            child: Row(
              children: [
                IconButton.outlined(
                  tooltip: l10n.hijriAdjustEarlierTooltip,
                  icon: const Icon(Icons.remove_rounded),
                  onPressed: adjustment > HijriCalendar.minAdjustment
                      ? () => save(adjustment - 1)
                      : null,
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        dateText,
                        textAlign: TextAlign.center,
                        style: textTheme.titleMedium?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        adjustmentText,
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall?.copyWith(
                          color: adjustment == 0
                              ? tokens.successColor
                              : tokens.warningColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.outlined(
                  tooltip: l10n.hijriAdjustLaterTooltip,
                  icon: const Icon(Icons.add_rounded),
                  onPressed: adjustment < HijriCalendar.maxAdjustment
                      ? () => save(adjustment + 1)
                      : null,
                ),
              ],
            ),
          ),
          if (adjustment != 0) ...[
            const SizedBox(height: AppSpacing.sm),
            TextButton.icon(
              icon: const Icon(Icons.restart_alt_rounded, size: 18),
              label: Text(l10n.hijriAdjustReset),
              onPressed: () => save(0),
            ),
          ],
        ],
      ),
    );
  }
}
