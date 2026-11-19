import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../reminders/data/jamaah_core_reminders.dart';
import '../../settings/data/settings_repository.dart';
import '../../widgets/services/home_widget_update_service.dart';
import '../domain/prayer_gender.dart';
import 'excused_period_service.dart';
import 'prayer_repository.dart';
import 'prayer_settings_repository.dart';

/// "ভাই" / "বোন", or null when not answered (everything is offered then).
final prayerGenderProvider = StreamProvider<PrayerGender?>((ref) {
  return ref
      .watch(settingsRepositoryProvider)
      .watchSettingValue(prayerGenderSettingKey)
      .map(prayerGenderFromValue);
});

/// The question was shown once (answered or "later").
final prayerGenderAskedProvider = StreamProvider<bool>((ref) {
  return ref
      .watch(settingsRepositoryProvider)
      .watchSettingValue(prayerGenderAskedSettingKey)
      .map((value) => value == '1');
});

/// The jamaat split into takbir-e-ula and masbuq (setting on; a man only,
/// see [jamaatSplitApplies]).
final prayerJamaatSplitProvider = StreamProvider<bool>((ref) {
  return ref
      .watch(settingsRepositoryProvider)
      .watchSettingValue(prayerJamaatSplitSettingKey)
      .map((value) => value == '1');
});

final prayerGenderServiceProvider = Provider<PrayerGenderService>(
  PrayerGenderService.new,
);

class PrayerGenderService {
  PrayerGenderService(this._ref);

  final Ref _ref;

  /// Saves [gender] and fits the app to it: a woman gets Jumu'ah tracking
  /// off and the jamaat reminders turned off (not deleted, G3); the core
  /// reminders follow the jamaat times only for a man. The widgets are
  /// redrawn with their buttons.
  Future<void> save(PrayerGender gender) async {
    final settings = _ref.read(settingsRepositoryProvider);
    final before = prayerGenderFromValue(
      await settings.getSettingValue(prayerGenderSettingKey),
    );
    await settings.setSettingValuesAtomic({
      prayerGenderSettingKey: gender.value,
      prayerGenderAskedSettingKey: '1',
    });
    if (before == gender) return;

    // Each step on its own: one failing must not stop the others.
    if (gender == PrayerGender.female) {
      await _try(() async {
        await _ref
            .read(prayerSettingsRepositoryProvider)
            .setJumuahTrackingEnabled(false);
        await _ref
            .read(prayerRepositoryProvider)
            .ensurePrayerLogsForDate(DateTime.now());
      });
      await _try(() async {
        await _ref.read(jamaahCoreRemindersProvider).turnOffSeparateReminders();
      });
    }
    // The excused-days switch is a sister's only.
    if (gender != PrayerGender.female) {
      await _try(() => _ref.read(excusedPeriodServiceProvider).turnOff());
    }
    await _try(() async {
      await _ref.read(jamaahCoreRemindersProvider).followAll();
    });
    // Awal for a woman, 30 minutes after the start otherwise (only the
    // reminders that still have an app time).
    await _try(() async {
      await _ref.read(jamaahCoreRemindersProvider).followGenderDefaults();
    });
    await _try(
      () => _ref.read(homeWidgetUpdateServiceProvider).syncAndRefresh(),
    );
  }

  /// The jamaat split on or off; the widgets get their buttons again.
  Future<void> setJamaatSplit(bool on) async {
    final settings = _ref.read(settingsRepositoryProvider);
    if (on) {
      await settings.setSettingValue(prayerJamaatSplitSettingKey, '1');
    } else {
      await settings.clearSettingValue(prayerJamaatSplitSettingKey);
    }
    await _try(() async {
      await _ref.read(homeWidgetUpdateServiceProvider).syncAndRefresh();
    });
  }

  /// "পরে": not asked again, nothing else changes.
  Future<void> markAsked() => _ref
      .read(settingsRepositoryProvider)
      .setSettingValue(prayerGenderAskedSettingKey, '1');

  static Future<void> _try(Future<void> Function() step) async {
    try {
      await step();
    } catch (_) {}
  }
}
