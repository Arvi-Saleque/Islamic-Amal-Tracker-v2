import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../onboarding/presentation/widgets/onboarding_choice_card.dart';
import '../../../settings/data/settings_repository.dart';
import '../../data/prayer_gender_service.dart';
import '../../domain/prayer_gender.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';

/// "ভাই" / "বোন" as two cards, each saying what it changes. Used by the
/// onboarding step, the one-time question on the prayer page and Profile.
class PrayerGenderChoices extends StatelessWidget {
  const PrayerGenderChoices({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final PrayerGender? selected;
  final ValueChanged<PrayerGender> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OnboardingChoiceCard(
          key: const ValueKey('prayer-gender.male'),
          icon: Icons.man_rounded,
          title: l10n.prayerGenderMale,
          description: l10n.prayerGenderMaleDescription,
          selected: selected == PrayerGender.male,
          onTap: () => onSelected(PrayerGender.male),
          accent: tokens.prayerAccent,
        ),
        const SizedBox(height: AppSpacing.md),
        OnboardingChoiceCard(
          key: const ValueKey('prayer-gender.female'),
          icon: Icons.woman_rounded,
          title: l10n.prayerGenderFemale,
          description: l10n.prayerGenderFemaleDescription,
          selected: selected == PrayerGender.female,
          onTap: () => onSelected(PrayerGender.female),
          accent: tokens.prayerAccent,
        ),
      ],
    );
  }
}

String prayerGenderLabel(AppLocalizations l10n, PrayerGender? gender) =>
    switch (gender) {
      PrayerGender.male => l10n.prayerGenderMale,
      PrayerGender.female => l10n.prayerGenderFemale,
      null => l10n.prayerGenderNotSet,
    };

/// Asks once, on the prayer page, people who had the app before the
/// question existed (gender plan G1). "পরে" or closing: never again, and
/// everything stays offered.
Future<void> maybeAskPrayerGender(BuildContext context, WidgetRef ref) async {
  // Straight from the settings table: a stream provider's `.future` read
  // without a listener stays paused in Riverpod 3 and never completes (the
  // first build never asked, 2026-11-17).
  final settings = ref.read(settingsRepositoryProvider);
  final asked =
      await settings.getSettingValue(prayerGenderAskedSettingKey) == '1';
  final gender = prayerGenderFromValue(
    await settings.getSettingValue(prayerGenderSettingKey),
  );
  if (asked || gender != null || !context.mounted) return;
  final service = ref.read(prayerGenderServiceProvider);
  // Marked first, so a second open of the page while the sheet is up, or an
  // app kill, does not ask again.
  await service.markAsked();
  if (!context.mounted) return;
  final picked = await showAppBottomSheet<PrayerGender>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _PrayerGenderSheet(),
  );
  if (picked != null) await service.save(picked);
}

/// Asks ভাই / বোন now, whether or not it was asked before (the
/// leaderboard: the boards are separate, so it needs the answer). Saves and
/// returns the pick; null when closed.
Future<PrayerGender?> askPrayerGender(BuildContext context, WidgetRef ref) async {
  final service = ref.read(prayerGenderServiceProvider);
  final picked = await showAppBottomSheet<PrayerGender>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _PrayerGenderSheet(),
  );
  if (picked != null) {
    await service.markAsked();
    await service.save(picked);
  }
  return picked;
}

class _PrayerGenderSheet extends StatelessWidget {
  const _PrayerGenderSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.prayerGenderTitle,
            style: textTheme.titleLarge?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.prayerGenderSubtitle,
            style: textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
          ),
          const SizedBox(height: AppSpacing.lg),
          PrayerGenderChoices(
            selected: null,
            onSelected: (gender) => Navigator.of(context).pop(gender),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            key: const ValueKey('prayer-gender.later'),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.prayerGenderLater),
          ),
        ],
      ),
    );
  }
}
