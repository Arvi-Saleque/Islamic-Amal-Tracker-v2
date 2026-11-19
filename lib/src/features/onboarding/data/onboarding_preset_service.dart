import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../routine_times/data/routine_amal_set.dart';
import '../../tracker/data/tracker_repository.dart';
import '../presentation/models/onboarding_starter_preset.dart';

final onboardingPresetServiceProvider = Provider<OnboardingPresetService>((
  ref,
) {
  return OnboardingPresetService(
    trackerRepository: ref.watch(trackerRepositoryProvider),
  );
});

/// Adds the onboarding starter preset's tracker items.
///
/// The user's decisions: one preset only, no reminders (the core reminders
/// cover prayers, azkar and bedtime), no pre-filled progress, item names in
/// the app language (2026-10-20); and the same regular amal a day template
/// brings, plus Surah Yasin and Waqiah, each in its routine time
/// (2026-11-19). So onboarding and the templates never make two copies.
class OnboardingPresetService {
  OnboardingPresetService({required TrackerRepository trackerRepository})
    : _set = RoutineAmalSetService(trackerRepository);

  final RoutineAmalSetService _set;

  Future<void> applyPreset(
    OnboardingStarterPreset preset, {
    required AppLocalizations l10n,
  }) async {
    await _set.apply(onboardingPresetItems(preset, l10n));
  }
}

/// What the preset adds, in the app language. Also shown as the preview on
/// the onboarding finish step, so the list there is exactly what is created.
List<RoutineAmalItem> onboardingPresetItems(
  OnboardingStarterPreset preset,
  AppLocalizations l10n,
) {
  return switch (preset) {
    OnboardingStarterPreset.dhikrQuran => onboardingAmalSet(l10n),
  };
}
