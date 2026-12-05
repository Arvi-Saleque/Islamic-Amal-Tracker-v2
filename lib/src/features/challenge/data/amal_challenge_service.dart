import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/routine_time_key.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../prayer/data/prayer_repository.dart';
import '../../routine_times/data/routine_amal_set.dart';
import '../../settings/data/settings_repository.dart';
import '../../tracker/data/dhikr_per_time.dart';
import '../../tracker/data/tracker_repository.dart';
import '../../tracker/presentation/dhikr/utils/dhikr_l10n_helper.dart';
import '../domain/amal_challenge.dart';
import 'challenge_preview.dart';

/// The synced setting that says the user joined (value: the day, yyyy-MM-dd).
String challengeSettingKey(AmalChallenge challenge) =>
    'challenge.${challenge.id}';

/// The challenge's dhikr as items of the routine amal set, so joining never
/// makes a second copy of a dhikr the user has (same rule as templates).
List<(ChallengeDhikr, RoutineAmalItem)> challengeAmalItems(
  AppLocalizations l10n,
  AmalChallenge challenge,
) {
  RoutineAmalItem? itemOf(ChallengeDhikr dhikr) => switch (dhikr.key) {
    'astaghfirullah' => RoutineAmalItem(
      key: dhikr.key,
      section: TrackerSection.dhikr,
      title: l10n.presetAstaghfirullah,
      categoryName: 'Istighfar',
      categoryCreateName: 'Istighfar',
      iconKey: 'repeat',
      targetValue: dhikr.perTime.toDouble(),
      unit: 'count',
      slots: dhikr.slots,
    ),
    'durood_shareef' => RoutineAmalItem(
      key: dhikr.key,
      section: TrackerSection.dhikr,
      title: l10n.presetDuroodShareef,
      categoryName: 'Durood',
      categoryCreateName: 'Durood',
      iconKey: 'favorite',
      targetValue: dhikr.perTime.toDouble(),
      unit: 'count',
      slots: dhikr.slots,
    ),
    'three_quls' => RoutineAmalItem(
      key: dhikr.key,
      section: TrackerSection.dhikr,
      title: l10n.presetThreeQuls,
      description: l10n.presetThreeQulsNote,
      categoryName: 'Tasbih',
      categoryCreateName: 'Tasbih',
      iconKey: 'menu_book',
      targetValue: dhikr.perTime.toDouble(),
      unit: 'count',
      slots: dhikr.slots,
    ),
    'allahumma_ajirni' => RoutineAmalItem(
      key: dhikr.key,
      section: TrackerSection.dhikr,
      title: l10n.presetAllahummaAjirni,
      description: l10n.presetAllahummaAjirniNote,
      categoryName: 'Istighfar',
      categoryCreateName: 'Istighfar',
      iconKey: 'repeat',
      targetValue: dhikr.perTime.toDouble(),
      unit: 'count',
      slots: dhikr.slots,
    ),
    'bismillahilladhi' => RoutineAmalItem(
      key: dhikr.key,
      section: TrackerSection.dhikr,
      title: l10n.presetBismillahilladhi,
      description: l10n.presetBismillahilladhiNote,
      categoryName: 'Tasbih',
      categoryCreateName: 'Tasbih',
      iconKey: 'auto_awesome',
      targetValue: dhikr.perTime.toDouble(),
      unit: 'count',
      slots: dhikr.slots,
    ),
    'hasbiyallahu' => RoutineAmalItem(
      key: dhikr.key,
      section: TrackerSection.dhikr,
      title: l10n.presetHasbiyallahu,
      description: l10n.presetHasbiyallahuNote,
      categoryName: 'Tasbih',
      categoryCreateName: 'Tasbih',
      iconKey: 'auto_awesome',
      targetValue: dhikr.perTime.toDouble(),
      unit: 'count',
      slots: dhikr.slots,
    ),
    _ => null,
  };
  return [
    for (final dhikr in challenge.dhikr)
      if (itemOf(dhikr) case final item?) (dhikr, item),
  ];
}

/// Each time's count of a dhikr the user had before joining, after the
/// challenge put it in [dhikr]'s times. Higher counts stay ("200 is the
/// minimum"):
/// - it had no times: its old day target spread over the new times, at
///   least [ChallengeDhikr.perTime] each (100 a day stays 40 each, 300 a
///   day becomes 60 each);
/// - it had times: those keep their count (at least the challenge's), the
///   new ones get the challenge's.
/// Returns the per-time count and every time's count; pure (tested).
(double, Map<String, double>) challengeSlotTargets({
  required ChallengeDhikr dhikr,
  required List<String> keysBefore,
  required String? metadataJson,
  required double? targetValue,
}) {
  final minimum = dhikr.perTime.toDouble();
  final keys = [
    ...keysBefore,
    for (final slot in dhikr.slots)
      if (!keysBefore.contains(RoutineTimeKey.builtin(slot).value))
        RoutineTimeKey.builtin(slot).value,
  ];
  if (keysBefore.isEmpty) {
    final day = targetValue ?? 0;
    final spread = keys.isEmpty ? 0.0 : (day / keys.length).ceilToDouble();
    final perTime = spread > minimum ? spread : minimum;
    return (perTime, {for (final key in keys) key: perTime});
  }
  Map<String, dynamic> metadata = const {};
  if (metadataJson != null && metadataJson.trim().isNotEmpty) {
    try {
      final decoded = jsonDecode(metadataJson);
      if (decoded is Map<String, dynamic>) metadata = decoded;
    } catch (_) {}
  }
  final stored = metadata[dhikrPerTimeKey];
  final own = metadata['slot_targets'];
  final oldPerTime = stored is num && stored > 0
      ? stored.toDouble()
      : (targetValue ?? 0);
  double oldOf(String key) {
    final value = own is Map ? own[key] : null;
    return value is num && value > 0 ? value.toDouble() : oldPerTime;
  }

  final perTime = oldPerTime > minimum ? oldPerTime : minimum;
  return (
    perTime,
    {
      for (final key in keys)
        key: keysBefore.contains(key)
            ? (oldOf(key) > minimum ? oldOf(key) : minimum)
            : minimum,
    },
  );
}

final amalChallengeServiceProvider = Provider<AmalChallengeService>((ref) {
  return AmalChallengeService(
    tracker: ref.watch(trackerRepositoryProvider),
    amalSet: ref.watch(routineAmalSetServiceProvider),
    settings: ref.watch(settingsRepositoryProvider),
  );
});

class AmalChallengeService {
  const AmalChallengeService({
    required TrackerRepository tracker,
    required RoutineAmalSetService amalSet,
    required SettingsRepository settings,
  }) : _tracker = tracker,
       _amalSet = amalSet,
       _settings = settings;

  final TrackerRepository _tracker;
  final RoutineAmalSetService _amalSet;
  final SettingsRepository _settings;

  /// What the user has of the challenge's dhikr (dhikr page items only: a
  /// dua book item is not counted, the challenge reads dhikr counts).
  Future<Map<String, (RoutineAmalState, TrackerItem?)>> states(
    AppLocalizations l10n,
    AmalChallenge challenge,
  ) => _amalSet.states([
    for (final (_, item) in challengeAmalItems(l10n, challenge)) item,
  ], pageItemsOnly: true);

  /// Adds the challenge's dhikr in their times (no copies, higher counts
  /// stay) and records the join.
  Future<void> join(
    AppLocalizations l10n,
    AmalChallenge challenge,
    DateTime today,
  ) async {
    final pairs = challengeAmalItems(l10n, challenge);
    final items = [for (final (_, item) in pairs) item];
    final before = await _amalSet.states(items, pageItemsOnly: true);
    await _amalSet.apply(items, pageItemsOnly: true);
    for (final (dhikr, amal) in pairs) {
      final (state, item) =
          before[amal.key] ?? (RoutineAmalState.missing, null);
      if (item == null) continue; // created with the challenge's count
      if (state == RoutineAmalState.present) {
        await _tracker.raiseDhikrPerTimeMinimum(
          item.id,
          dhikr.perTime.toDouble(),
        );
        continue;
      }
      final (perTime, slots) = challengeSlotTargets(
        dhikr: dhikr,
        keysBefore: [
          for (final key in RoutineTimeKey.listFromValue(item.routineSlot))
            key.value,
        ],
        metadataJson: item.metadataJson,
        targetValue: item.targetValue,
      );
      await _tracker.setDhikrPerTime(item.id, perTime, slotTargets: slots);
    }
    await _settings.setSettingValue(
      challengeSettingKey(challenge),
      _isoDay(today),
    );
  }
}

String _isoDay(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

/// The day the user joined [challengeId], or null.
final challengeJoinedProvider = StreamProvider.family<String?, String>((
  ref,
  challengeId,
) {
  return ref
      .watch(settingsRepositoryProvider)
      .watchSettingValue('challenge.$challengeId')
      .map((value) => value == null || value.isEmpty ? null : value);
});

AmalChallenge? _challengeById(String id) =>
    niyamahWeek1.id == id ? niyamahWeek1 : null;

final _challengePrayerLogsProvider =
    StreamProvider.family<List<PrayerLog>, String>((ref, id) {
      final challenge = _challengeById(id)!;
      return ref
          .watch(prayerRepositoryProvider)
          .watchPrayerLogsBetween(challenge.start, challenge.lastDay);
    });

final _challengeDhikrLogsProvider =
    StreamProvider.family<List<DhikrLog>, String>((ref, id) {
      final challenge = _challengeById(id)!;
      return ref
          .watch(trackerRepositoryProvider)
          .watchDhikrLogsBetween(challenge.start, challenge.lastDay);
    });

final _challengeDhikrItemsProvider = StreamProvider<List<TrackerItem>>((ref) {
  return ref.watch(trackerRepositoryProvider).watchItems(TrackerSection.dhikr);
});

/// The challenge's days so far (up to today), from the prayer and dhikr logs.
final challengeDaysProvider =
    Provider.family<AsyncValue<List<ChallengeDay>>, String>((ref, id) {
      final challenge = _challengeById(id);
      if (challenge == null) return const AsyncValue.data([]);
      if (kChallengePreview) {
        return AsyncValue.data(challengePreviewDays(challenge));
      }
      final today = ref.watch(todayDateProvider);
      final prayers = ref.watch(_challengePrayerLogsProvider(id));
      final logs = ref.watch(_challengeDhikrLogsProvider(id));
      final items = ref.watch(_challengeDhikrItemsProvider);
      if (prayers.hasError) {
        return AsyncValue.error(prayers.error!, prayers.stackTrace!);
      }
      if (logs.hasError) return AsyncValue.error(logs.error!, logs.stackTrace!);
      final prayerList = prayers.value;
      final logList = logs.value;
      final itemList = items.value;
      if (prayerList == null || logList == null || itemList == null) {
        return const AsyncValue.loading();
      }
      return AsyncValue.data(
        challengeDays(
          challenge: challenge,
          today: today,
          prayers: prayerList,
          logs: logList,
          items: itemList,
        ),
      );
    });

/// Pure part of [challengeDaysProvider] (tested).
List<ChallengeDay> challengeDays({
  required AmalChallenge challenge,
  required DateTime today,
  required List<PrayerLog> prayers,
  required List<DhikrLog> logs,
  required List<TrackerItem> items,
}) {
  final keyOfItem = {
    for (final item in items)
      item.id: DhikrL10nHelper.canonicalItemTitleKey(item.title),
  };
  final wanted = {for (final dhikr in challenge.dhikr) dhikr.key};
  final days = <ChallengeDay>[];
  for (var index = 0; index < challenge.days; index++) {
    final date = challenge.dayAt(index);
    if (date.isAfter(today)) break;
    final counts = <String, int>{};
    for (final log in logs) {
      if (!_sameDay(log.logDate, date)) continue;
      final title = log.itemTitleSnapshot ?? log.snapshotItemTitle;
      final key =
          keyOfItem[log.trackerItemId] ??
          (title == null ? null : DhikrL10nHelper.canonicalItemTitleKey(title));
      if (key == null || !wanted.contains(key)) continue;
      counts[key] = (counts[key] ?? 0) + log.completedCount;
    }
    days.add(
      challengeDayOf(
        challenge: challenge,
        date: date,
        prayers: [
          for (final log in prayers)
            if (_sameDay(log.prayerDate, date))
              ChallengePrayerMark(
                prayerName: log.prayerName,
                fardStatus: log.fardStatus,
                isJumuah: log.isJumuah,
                jumuahStatus: log.jumuahStatus,
              ),
        ],
        dhikrCounts: counts,
      ),
    );
  }
  return days;
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
