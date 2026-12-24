import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/sync/sync_metadata_dao.dart';
import '../../settings/data/settings_repository.dart';
import '../domain/journey_models.dart';
import '../domain/journey_pace.dart';

/// Where the journey lives (J1): on this phone only, per account.
///
/// - `quran.journey`: every account's journey on this phone, by account id
///   (`{"<account>": {…JourneyState…}}`). Written at checkpoints only: a
///   finished session, a settings change, a mushaf entry, a recovery.
/// - `quran.journey.live`: each account's one session running now (at
///   most one per account), written every few seconds while it runs.
///
/// Both are device-only app settings (never pushed to the cloud; kept on
/// sign-out like the phone's language), so each value is filtered by the
/// account signed in now: a second account on the same phone never sees
/// or changes the first one's journey. Moving to the cloud later is one
/// key change (`docs/notes/quran-journey-j1.md`).
const quranJourneyKey = 'quran.journey';
const quranJourneyLiveKey = 'quran.journey.live';

/// The person's learned reading and listening paces (J2), per account.
const quranJourneyPaceKey = 'quran.journey.pace';

/// The guest's account id.
const journeyGuestAccount = 'guest';

/// A key-value place; the app's settings table, a map in tests.
abstract class JourneyKeyValue {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> remove(String key);
}

class SettingsJourneyKeyValue implements JourneyKeyValue {
  SettingsJourneyKeyValue(this._settings);
  final SettingsRepository _settings;

  @override
  Future<String?> read(String key) => _settings.getSettingValue(key);

  @override
  Future<void> write(String key, String value) =>
      _settings.setSettingValue(key, value);

  @override
  Future<void> remove(String key) => _settings.clearSettingValue(key);
}

class MemoryJourneyKeyValue implements JourneyKeyValue {
  final Map<String, String> values = {};
  int writes = 0;

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    writes++;
    values[key] = value;
  }

  @override
  Future<void> remove(String key) async => values.remove(key);
}

class JourneyStore {
  JourneyStore(this._kv, {required Future<String> Function() accountId})
    : _accountId = accountId;

  final JourneyKeyValue _kv;
  final Future<String> Function() _accountId;

  Future<String> accountId() => _accountId();

  Future<Map<String, Object?>> _all() async {
    final raw = await _kv.read(quranJourneyKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final json = jsonDecode(raw);
      return json is Map<String, Object?> ? json : {};
    } on FormatException {
      return {};
    }
  }

  /// The signed-in account's journey; null when there is none, or when it
  /// was written by a newer app ([isNewer] then true: nothing is saved
  /// over it).
  Future<({JourneyState? state, bool isNewer})> load({
    required int ayahCount,
  }) async {
    final account = await _accountId();
    final raw = (await _all())[account];
    if (raw == null) return (state: null, isNewer: false);
    if (raw is Map &&
        raw['v'] is int &&
        (raw['v'] as int) > JourneyState.version) {
      return (state: null, isNewer: true);
    }
    final state = JourneyState.fromJson(raw, ayahCount: ayahCount);
    if (state != null && state.config.accountId != account) {
      return (state: null, isNewer: false);
    }
    return (state: state, isNewer: false);
  }

  /// Saves [state] for its own account (refused for another account).
  Future<bool> save(JourneyState state) async {
    final account = await _accountId();
    if (state.config.accountId != account) return false;
    final all = await _all();
    final current = all[account];
    if (current is Map &&
        current['v'] is int &&
        (current['v'] as int) > JourneyState.version) {
      return false;
    }
    all[account] = state.toJson();
    await _kv.write(quranJourneyKey, jsonEncode(all));
    return true;
  }

  /// Removes the signed-in account's journey.
  Future<void> delete() async {
    final account = await _accountId();
    final all = await _all();
    if (all.remove(account) == null) return;
    if (all.isEmpty) {
      await _kv.remove(quranJourneyKey);
    } else {
      await _kv.write(quranJourneyKey, jsonEncode(all));
    }
  }

  Future<Map<String, Object?>> _allLive() async {
    final raw = await _kv.read(quranJourneyLiveKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final json = jsonDecode(raw);
      return json is Map<String, Object?> ? json : {};
    } on FormatException {
      return {};
    }
  }

  /// The signed-in account's running (or interrupted) session. Another
  /// account's stays where it is, untouched, for when it signs in again.
  Future<JourneyLiveSession?> loadLive() async {
    final account = await _accountId();
    final raw = (await _allLive())[account];
    final live = raw == null
        ? null
        : JourneyLiveSession.decode(jsonEncode(raw));
    if (live == null || live.ownerId != account) return null;
    return live;
  }

  Future<void> saveLive(JourneyLiveSession live) async {
    final account = await _accountId();
    if (live.ownerId != account) return;
    final all = await _allLive();
    all[account] = live.toJson();
    await _kv.write(quranJourneyLiveKey, jsonEncode(all));
  }

  Future<void> clearLive() async {
    final account = await _accountId();
    final all = await _allLive();
    if (all.remove(account) == null) return;
    if (all.isEmpty) {
      await _kv.remove(quranJourneyLiveKey);
    } else {
      await _kv.write(quranJourneyLiveKey, jsonEncode(all));
    }
  }
}

extension JourneyPaceStore on JourneyStore {
  Future<JourneyPaceModel> loadPace() async {
    final raw = await _kv.read(quranJourneyPaceKey);
    if (raw == null) return const JourneyPaceModel();
    try {
      final all = jsonDecode(raw);
      if (all is! Map) return const JourneyPaceModel();
      return JourneyPaceModel.fromJson(all[await _accountId()]);
    } on FormatException {
      return const JourneyPaceModel();
    }
  }

  Future<void> savePace(JourneyPaceModel model) async {
    Map<String, Object?> all = {};
    final raw = await _kv.read(quranJourneyPaceKey);
    if (raw != null) {
      try {
        final json = jsonDecode(raw);
        if (json is Map<String, Object?>) all = json;
      } on FormatException {
        all = {};
      }
    }
    all[await _accountId()] = model.toJson();
    await _kv.write(quranJourneyPaceKey, jsonEncode(all));
  }
}

final journeyKeyValueProvider = Provider<JourneyKeyValue>(
  (ref) => SettingsJourneyKeyValue(ref.watch(settingsRepositoryProvider)),
);

final journeyStoreProvider = Provider<JourneyStore>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return JourneyStore(
    ref.watch(journeyKeyValueProvider),
    accountId: () async =>
        await SyncMetadataDao(db).getValue(SyncMetadataKeys.currentUserId) ??
        journeyGuestAccount,
  );
});
