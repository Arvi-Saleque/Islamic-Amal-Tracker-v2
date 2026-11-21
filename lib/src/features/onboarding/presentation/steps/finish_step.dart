import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_preset.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../core/utils/prayer_settings_localizer.dart';
import '../../../day_planner/presentation/planner_visuals.dart';
import '../../../prayer/data/prayer_settings_repository.dart';
import '../../../routine_times/data/routine_amal_set.dart';
import '../../../routine_times/domain/routine_time.dart';
import '../../../routine_times/presentation/sleep_time.dart';
import '../../../routine_times/routine_times_providers.dart';
import '../../../routines/presentation/widgets/routine_helpers.dart';
import '../../../tracker/presentation/widgets/arabic_name.dart';
import '../../data/onboarding_preset_service.dart';
import '../models/onboarding_mode.dart';
import '../models/onboarding_starter_preset.dart';
import '../providers/onboarding_controller.dart';
import '../providers/onboarding_form_state.dart';

// The last onboarding step (redesigned 2026-11-21, the user's request: the
// preset and the sleep time came after five big settings cards, so the page
// made no sense without scrolling). Now: how to start (preset or empty),
// the preset's day by time, the sleep time, then the settings in one small
// card.

class FinishStep extends ConsumerWidget {
  const FinishStep({
    required this.formState,
    required this.selectedLocaleCode,
    required this.selectedTheme,
    super.key,
  });

  final OnboardingFormState formState;
  final String? selectedLocaleCode;
  final AppThemePreset selectedTheme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final presetSelected = formState.mode != OnboardingMode.manual;

    return ListView(
      children: [
        Text(
          l10n.onboardingFinishReadyTitle,
          style: textTheme.headlineSmall?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.onboardingFinishStartSmallMessage,
          style: textTheme.bodyMedium?.copyWith(
            color: tokens.textSecondary,
            height: AppLineHeights.normal,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _StarterChoice(formState: formState),
        if (presetSelected) ...[
          const SizedBox(height: AppSpacing.md),
          _PresetDayPreview(preset: formState.starterPreset),
        ],
        const SizedBox(height: AppSpacing.md),
        _SleepCard(
          beforeSleepItems: presetSelected
              ? [
                  for (final item in onboardingPresetItems(
                    formState.starterPreset,
                    l10n,
                  ))
                    if (item.slots.contains(RoutineSlot.beforeSleep))
                      _shortTitle(item.title),
                ]
              : const [],
        ),
        const SizedBox(height: AppSpacing.md),
        _SettingsCard(
          selectedLocaleCode: selectedLocaleCode,
          selectedTheme: selectedTheme,
          notificationsEnabled: formState.notificationsEnabled,
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}

/// A name without its Arabic ("লা ইলাহা ... · لا إله ..." → its Bangla).
String _shortTitle(String title) => splitArabicName(title).name ?? title;

/// A rounded card on the step.
class _StepCard extends StatelessWidget {
  const _StepCard({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: EdgeInsets.all(tokens.cardPadding),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor),
      ),
      child: child,
    );
  }
}

/// A card's title with a small note at its end.
class _CardTitle extends StatelessWidget {
  const _CardTitle(this.title, {this.note});

  final String title;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Expanded(
          child: Text(
            title,
            style: textTheme.titleSmall?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (note != null)
          Text(
            note!,
            style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
          ),
      ],
    );
  }
}

/// Start with the preset or with an empty tracker: two small cards side by
/// side.
class _StarterChoice extends ConsumerWidget {
  const _StarterChoice({required this.formState});

  final OnboardingFormState formState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final controller = ref.read(onboardingControllerProvider.notifier);
    final presetSelected = formState.mode != OnboardingMode.manual;
    final preset = formState.starterPreset;
    final count = onboardingPresetItems(preset, l10n).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.onboardingStarterChoiceTitle,
          style: textTheme.titleMedium?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _CompactChoice(
                  key: const ValueKey('onboarding-starter-preset'),
                  title: preset.label(l10n),
                  subtitle: l10n.onboardingStarterPresetShort(
                    AppTimeFormatter.localizeDigits('$count', l10n.localeName),
                  ),
                  selected: presetSelected,
                  accent: tokens.amalAccent,
                  onTap: () => controller.selectStarterPreset(preset),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _CompactChoice(
                  key: const ValueKey('onboarding-starter-manual'),
                  title: l10n.onboardingStarterManualTitle,
                  subtitle: l10n.onboardingStarterManualShort,
                  selected: !presetSelected,
                  accent: tokens.settingsAccent,
                  onTap: () => controller.selectMode(OnboardingMode.manual),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CompactChoice extends StatelessWidget {
  const _CompactChoice({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.accent,
    required this.onTap,
    super.key,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(tokens.cardRadius);

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? Color.alphaBlend(
                accent.withValues(alpha: 0.10),
                tokens.cardBackground,
              )
            : tokens.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? accent : tokens.borderColor,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: textTheme.titleSmall?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 20,
                  color: selected ? accent : tokens.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// What the preset adds, by time of day like the routine page: "প্রতি
/// নামাজের পর" first, then each time in day order, every amal a small chip
/// (a dhikr with its count per time). Exactly what gets created.
class _PresetDayPreview extends StatelessWidget {
  const _PresetDayPreview({required this.preset});

  final OnboardingStarterPreset preset;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final items = onboardingPresetItems(preset, l10n);
    String n(num value) =>
        AppTimeFormatter.localizeDigits('${value.round()}', l10n.localeName);

    bool everyPrayer(RoutineAmalItem item) => item.slots.length >= 5;
    final groups = <String, List<RoutineAmalItem>>{};
    for (final item in items) {
      final key = everyPrayer(item)
          ? 'every'
          : item.slots.map((slot) => slot.value).join(',');
      groups.putIfAbsent(key, () => []).add(item);
    }
    int order(List<RoutineAmalItem> group) {
      final item = group.first;
      if (everyPrayer(item)) return -1;
      return item.slots.isEmpty
          ? 999
          : item.slots
                .map((slot) => slot.index)
                .reduce((a, b) => a < b ? a : b);
    }

    final ordered = groups.values.toList()
      ..sort((a, b) {
        final byTime = order(a).compareTo(order(b));
        return byTime != 0
            ? byTime
            : a.first.slots.length.compareTo(b.first.slots.length);
      });
    final times = {for (final item in items) ...item.slots};

    String label(RoutineAmalItem item) => everyPrayer(item)
        ? l10n.onboardingPresetAfterEveryPrayer
        : item.slots.map((slot) => routineSlotLabel(l10n, slot)).join(', ');

    Widget chip(RoutineAmalItem item) => Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: tokens.cardBackgroundSoft,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: _shortTitle(item.title)),
            if (item.section == TrackerSection.dhikr &&
                item.targetValue != null)
              TextSpan(
                text: ' ${n(item.targetValue!)}',
                style: TextStyle(color: tokens.textMuted),
              ),
          ],
        ),
        style: textTheme.bodySmall?.copyWith(color: tokens.textPrimary),
      ),
    );

    return _StepCard(
      key: const ValueKey('onboarding-preset-preview'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle(
            l10n.onboardingPresetDayTitle,
            note: l10n.onboardingPresetDaySummary(
              n(items.length),
              n(times.length),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          for (var i = 0; i < ordered.length; i++) ...[
            if (i > 0) Divider(height: 1, color: tokens.dividerColor),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 92,
                    child: Text(
                      label(ordered[i].first),
                      style: textTheme.labelMedium?.copyWith(
                        color: tokens.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [for (final item in ordered[i]) chip(item)],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${l10n.onboardingPresetPerTimeNote} '
            '${l10n.onboardingPresetNoReminders}',
            style: textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
              height: AppLineHeights.normal,
            ),
          ),
        ],
      ),
    );
  }
}

/// "When do you sleep?" right under the day it shapes: with the preset it
/// says when its "before sleep" amal will be.
class _SleepCard extends ConsumerWidget {
  const _SleepCard({required this.beforeSleepItems});

  /// The preset's "before sleep" amal (none without the preset).
  final List<String> beforeSleepItems;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final chosen = chosenSleepMinute(
      ref.watch(routineTimesProvider).value ?? const [],
    );
    final note = chosen != null && beforeSleepItems.isNotEmpty
        ? l10n.onboardingSleepBeforeNote(
            beforeSleepItems.join(', '),
            plannerClock(chosen - beforeSleepMinutes, l10n.localeName),
            plannerClock(chosen, l10n.localeName),
          )
        : l10n.sleepTimeBody;

    return _StepCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle(l10n.sleepTimeQuestion),
          const SizedBox(height: AppSpacing.sm),
          const SleepTimeChips(),
          const SizedBox(height: AppSpacing.sm),
          Text(
            note,
            style: textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
              height: AppLineHeights.normal,
            ),
          ),
        ],
      ),
    );
  }
}

/// What was set on the earlier steps, in one small card.
class _SettingsCard extends ConsumerWidget {
  const _SettingsCard({
    required this.selectedLocaleCode,
    required this.selectedTheme,
    required this.notificationsEnabled,
  });

  final String? selectedLocaleCode;
  final AppThemePreset selectedTheme;
  final bool notificationsEnabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final settings = ref.watch(prayerTimeSettingsProvider);

    final entries = <(String, String)>[
      (
        l10n.onboardingSummaryLanguage,
        _languageLabel(selectedLocaleCode, l10n),
      ),
      (l10n.onboardingSummaryTheme, _themeLabel(selectedTheme, l10n)),
      (
        l10n.onboardingSummaryLocation,
        settings.maybeWhen(
          data: (value) {
            if (!value.hasLocation) return l10n.onboardingNotSetYet;
            final label = value.locationLabel?.trim();
            return label == null || label.isEmpty
                ? l10n.currentLocation
                : label;
          },
          orElse: () => l10n.onboardingNotSetYet,
        ),
      ),
      (
        l10n.onboardingSummaryPrayerRules,
        settings.maybeWhen(
          data: (value) => [
            PrayerSettingsLocalizer.madhabLabel(context, value.madhab),
            PrayerSettingsLocalizer.methodLabel(
              context,
              value.calculationMethod,
            ),
          ].join(' • '),
          orElse: () => l10n.onboardingNotSetYet,
        ),
      ),
      (
        l10n.onboardingSummaryNotifications,
        notificationsEnabled
            ? l10n.onboardingSummaryNotificationsEnabled
            : l10n.onboardingNotNow,
      ),
    ];

    return _StepCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle(
            l10n.onboardingSettingsTitle,
            note: l10n.onboardingSettingsLater,
          ),
          const SizedBox(height: AppSpacing.sm),
          LayoutBuilder(
            builder: (context, constraints) {
              final cell = (constraints.maxWidth - AppSpacing.md) / 2;
              return Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final (label, value) in entries)
                    SizedBox(
                      width: cell,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: textTheme.labelSmall?.copyWith(
                              color: tokens.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            value,
                            style: textTheme.bodyMedium?.copyWith(
                              color: tokens.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

String _languageLabel(String? localeCode, AppLocalizations l10n) {
  return switch (localeCode) {
    'bn' => l10n.onboardingBangla,
    'en' => l10n.onboardingEnglish,
    _ => l10n.onboardingSummarySystemDefault,
  };
}

String _themeLabel(AppThemePreset theme, AppLocalizations l10n) {
  return switch (theme) {
    AppThemePreset.minimalWhite => l10n.themeMinimalWhite,
    AppThemePreset.softGreen => l10n.themeSoftGreen,
    AppThemePreset.ivoryGold => l10n.themeIvoryGold,
    AppThemePreset.blackGold => l10n.themeBlackGold,
    AppThemePreset.ramadanEmber => l10n.themeRamadanEmber,
    AppThemePreset.mosqueAqua => l10n.themeMosqueAqua,
    AppThemePreset.emeraldEmber => l10n.themeEmeraldEmber,
    AppThemePreset.deepTealNight => l10n.themeDeepTealNight,
    AppThemePreset.manuscriptSepia => l10n.themeManuscriptSepia,
    AppThemePreset.lanternGold => l10n.themeLanternGold,
    AppThemePreset.iamLight => l10n.themeIamLight,
    AppThemePreset.iamDark => l10n.themeIamDark,
  };
}
