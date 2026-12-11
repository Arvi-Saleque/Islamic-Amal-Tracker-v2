import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../settings/data/settings_repository.dart';
import '../domain/prayer_gender.dart';
import 'prayer_time_models.dart';

const _jumuahTrackingEnabledKey = 'prayer.jumuah_tracking_enabled';
const _latitudeKey = 'prayer.time.latitude';
const _longitudeKey = 'prayer.time.longitude';
const _locationLabelKey = 'prayer.time.location_label';
const _calculationMethodKey = 'prayer.time.calculation_method';
const _madhabKey = 'prayer.time.madhab';
const _highLatitudeRuleKey = 'prayer.time.high_latitude_rule';
const _offsetKeyPrefix = 'prayer.time.offset.';
const _timezoneKey = 'prayer.time.timezone';

/// The saved location's IANA timezone; the Hijri date also reads it.
const prayerTimeZoneSettingKey = _timezoneKey;

String _offsetKey(String prayer) => '$_offsetKeyPrefix$prayer';

final prayerSettingsRepositoryProvider = Provider<PrayerSettingsRepository>((
  ref,
) {
  return PrayerSettingsRepository(
    database: ref.watch(appDatabaseProvider),
    settingsRepository: ref.watch(settingsRepositoryProvider),
  );
});

/// Whether Friday's Dhuhr is Jumu'ah for this person ([jumuahActiveFor]).
final jumuahTrackingEnabledProvider = StreamProvider<bool>((ref) {
  return ref
      .watch(prayerSettingsRepositoryProvider)
      .watchJumuahTrackingEnabled();
});

/// Whether [date]'s Dhuhr is shown as Jumu'ah (a Friday, [jumuahActiveFor]).
/// Every place that names Dhuhr on a day reads this, so a brother sees
/// Jumu'ah everywhere on Friday (the owner, 2026-12-11).
final jumuahOnDateProvider = Provider.family<bool, DateTime>((ref, date) {
  if (date.weekday != DateTime.friday) return false;
  return ref.watch(jumuahTrackingEnabledProvider).value ?? false;
});

/// [jumuahOnDateProvider] for today (Home shows today only).
bool watchJumuahToday(WidgetRef ref) {
  final now = DateTime.now();
  return ref.watch(
    jumuahOnDateProvider(DateTime(now.year, now.month, now.day)),
  );
}

/// The "Jumu'ah on Friday" switch itself (only asked when the person did not
/// say brother or sister).
final jumuahSwitchProvider = StreamProvider<bool>((ref) {
  return ref.watch(prayerSettingsRepositoryProvider).watchJumuahSwitch();
});

final prayerTimeSettingsProvider = StreamProvider<PrayerTimeSettings>((ref) {
  return ref.watch(prayerSettingsRepositoryProvider).watchPrayerTimeSettings();
});

class PrayerSettingsRepository {
  PrayerSettingsRepository({
    required AppDatabase database,
    required SettingsRepository settingsRepository,
  }) : _database = database,
       _settingsRepository = settingsRepository;

  final AppDatabase _database;
  final SettingsRepository _settingsRepository;

  /// Whether Friday's Dhuhr is Jumu'ah ([jumuahActiveFor]): a brother
  /// always, a sister never, otherwise the switch. Prayer logs, widgets,
  /// reminders and the prayer page all read this.
  Stream<bool> watchJumuahTrackingEnabled() {
    final query = _database.select(_database.appSettings)
      ..where(
        (setting) =>
            (setting.key.equals(_jumuahTrackingEnabledKey) |
                setting.key.equals(prayerGenderSettingKey)) &
            setting.deletedAt.isNull(),
      );

    return query.watch().map((rows) {
      String? value(String key) =>
          rows.where((row) => row.key == key).firstOrNull?.value;
      return jumuahActiveFor(
        prayerGenderFromValue(value(prayerGenderSettingKey)),
        trackingSetting: value(_jumuahTrackingEnabledKey) == 'true',
      );
    }).distinct();
  }

  /// The switch alone ("শুক্রবার জুমুয়া ব্যবহার করুন"), for the switch.
  Stream<bool> watchJumuahSwitch() {
    final query = _database.select(_database.appSettings)
      ..where(
        (setting) =>
            setting.key.equals(_jumuahTrackingEnabledKey) &
            setting.deletedAt.isNull(),
      );
    return query.watchSingleOrNull().map((setting) => setting?.value == 'true');
  }

  Future<bool> getJumuahTrackingEnabled() async {
    return jumuahActiveFor(
      prayerGenderFromValue(
        await _settingsRepository.getSettingValue(prayerGenderSettingKey),
      ),
      trackingSetting:
          await _settingsRepository.getSettingValue(
            _jumuahTrackingEnabledKey,
          ) ==
          'true',
    );
  }

  Future<void> setJumuahTrackingEnabled(bool enabled) {
    return _settingsRepository.setSettingValue(
      _jumuahTrackingEnabledKey,
      enabled ? 'true' : 'false',
    );
  }

  Stream<PrayerTimeSettings> watchPrayerTimeSettings() {
    final query = _database.select(_database.appSettings)
      ..where((setting) => setting.deletedAt.isNull());
    // app_settings holds every app setting; only re-emit when the prayer
    // settings themselves change so unrelated toggles (theme, language, …)
    // do not recompute prayer times and reschedule reminders.
    return query
        .watch()
        .map((settings) => _prayerTimeSettingsFromRows(settings))
        .distinct();
  }

  Future<PrayerTimeSettings> getPrayerTimeSettings() async {
    final settings = await _settingsRepository.getAllSettingValues();
    return _prayerTimeSettingsFromMap(settings);
  }

  Future<void> savePrayerTimeSettings(PrayerTimeSettings settings) async {
    final values = <String, String>{
      if (settings.latitude != null) _latitudeKey: '${settings.latitude}',
      if (settings.longitude != null) _longitudeKey: '${settings.longitude}',
      _locationLabelKey: (settings.locationLabel ?? '').trim(),
      _calculationMethodKey: settings.calculationMethod.name,
      _madhabKey: settings.madhab.name,
      _highLatitudeRuleKey: settings.highLatitudeRule.name,
      for (final prayer in PrayerTimeOffsets.prayerKeys)
        _offsetKey(prayer): '${settings.offsets.valueFor(prayer)}',
      if (settings.timezone != null) _timezoneKey: settings.timezone!.trim(),
    };

    await _settingsRepository.setSettingValuesAtomic(values);
  }

  /// Saves only the IANA zone prayer times are expressed in.
  Future<void> savePrayerTimeZone(String timezone) async {
    await _settingsRepository.setSettingValuesAtomic({
      _timezoneKey: timezone.trim(),
    });
  }

  Future<void> savePrayerLocation({
    required double latitude,
    required double longitude,
    required String locationLabel,
    String? timezone,
  }) async {
    final values = <String, String>{
      _latitudeKey: '$latitude',
      _longitudeKey: '$longitude',
      _locationLabelKey: locationLabel.trim(),
      if (timezone != null) _timezoneKey: timezone.trim(),
    };

    await _settingsRepository.setSettingValuesAtomic(values);
  }
}

PrayerTimeSettings _prayerTimeSettingsFromRows(List<AppSetting> rows) {
  return _prayerTimeSettingsFromMap({
    for (final row in rows) row.key: row.value,
  });
}

PrayerTimeSettings _prayerTimeSettingsFromMap(
  Map<String, String> settingsByKey,
) {
  return PrayerTimeSettings(
    latitude: double.tryParse(settingsByKey[_latitudeKey] ?? ''),
    longitude: double.tryParse(settingsByKey[_longitudeKey] ?? ''),
    locationLabel: settingsByKey[_locationLabelKey],
    calculationMethod: PrayerCalculationMethod.fromName(
      settingsByKey[_calculationMethodKey],
    ),
    madhab: PrayerMadhab.fromName(settingsByKey[_madhabKey]),
    highLatitudeRule: HighLatitudeRule.fromName(
      settingsByKey[_highLatitudeRuleKey],
    ),
    offsets: _offsetsFromMap(settingsByKey),
    timezone: _nonEmpty(settingsByKey[_timezoneKey]),
  );
}

String? _nonEmpty(String? value) {
  final trimmed = value?.trim() ?? '';
  return trimmed.isEmpty ? null : trimmed;
}

/// Offsets saved by the user; prayers without a saved value fall back to the
/// default (Bangladesh) preset.
PrayerTimeOffsets _offsetsFromMap(Map<String, String> settingsByKey) {
  var offsets = PrayerTimeOffsets.defaults;
  for (final prayer in PrayerTimeOffsets.prayerKeys) {
    final raw = settingsByKey[_offsetKey(prayer)];
    final value = raw == null ? null : int.tryParse(raw.trim());
    if (value != null) {
      offsets = offsets.withValue(prayer, value);
    }
  }
  return offsets;
}
