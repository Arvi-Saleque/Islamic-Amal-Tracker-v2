import 'dart:convert';

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/routine_time_key.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../reminders/data/dhikr_interval_service.dart';
import '../../routine_times/data/routine_amal_set.dart';
import '../../settings/data/settings_repository.dart';
import '../../tracker/data/dhikr_per_time.dart';
import '../../tracker/data/tracker_repository.dart';
import '../domain/amal_challenge.dart';
import 'challenge_cards.dart';
import 'challenge_preview.dart';

/// The synced setting that says the user joined (value: the day, yyyy-MM-dd).
String challengeSettingKey(AmalChallenge challenge) =>
    'challenge.${challenge.id}';

/// Miswak after the five prayers (the amal page's "Miswak starter"), added
/// on join so every prayer time has an amal next to its dhikr and the
/// routine shows its kind chips (the owner, 2026-12-06). Not counted by the
/// challenge.
List<RoutineAmalItem> challengeExtraAmalItems(AppLocalizations l10n) => [
  RoutineAmalItem(
    key: 'use_miswak',
    section: TrackerSection.dailyAmal,
    title: l10n.presetUseMiswak,
    categoryName: 'Miswak',
    categoryCreateName: l10n.presetCategoryMiswak,
    iconKey: 'checklist',
    slots: const [
      RoutineSlot.afterFajr,
      RoutineSlot.afterDhuhr,
      RoutineSlot.afterAsr,
      RoutineSlot.afterMaghrib,
      RoutineSlot.afterIsha,
    ],
    legacyKeys: const [
      'miswak_fajr',
      'miswak_dhuhr',
      'miswak_asr',
      'miswak_maghrib',
      'miswak_isha',
    ],
  ),
];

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
      // The item Durood reminders make ("Durood" / "দরুদ") is the same
      // dhikr: no second copy, and it counts.
      aliases: [
        for (final entry in challengeKeyAliases.entries)
          if (entry.value == dhikr.key) entry.key,
      ],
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
    ...challengeExtraAmalItems(l10n),
  ], pageItemsOnly: true);

  /// Adds the challenge's dhikr in their times (no copies, higher counts
  /// stay) and the extra amal, and records the join.
  Future<void> join(
    AppLocalizations l10n,
    AmalChallenge challenge,
    DateTime today,
  ) async {
    final pairs = challengeAmalItems(l10n, challenge);
    final items = [for (final (_, item) in pairs) item];
    final before = await _amalSet.states(items, pageItemsOnly: true);
    await _amalSet.apply([
      ...items,
      ...challengeExtraAmalItems(l10n),
    ], pageItemsOnly: true);
    for (final (dhikr, amal) in pairs) {
      final (state, item) =
          before[amal.key] ?? (RoutineAmalState.missing, null);
      if (item == null) continue; // created with the challenge's count
      if (dhikr.anyTime) {
        // A day target of 100 or more stays (the owner, 2026-12-06).
        await _tracker.raiseDhikrDayTargetMinimum(
          item.id,
          dhikr.dayTarget.toDouble(),
        );
        continue;
      }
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
    await tagCards(l10n, challenge);
    for (final oldId in oldChallengeIds) {
      if (oldId != challenge.id) {
        await _settings.clearSettingValue('challenge.$oldId');
      }
    }
    await _settings.setSettingValue(
      challengeSettingKey(challenge),
      _isoDay(today),
    );
  }
}

extension AmalChallengeCards on AmalChallengeService {
  /// Puts the challenge's tag on one card per dhikr
  /// ([challengeCardChoice]) and takes it off any other card; fixes the
  /// morning/evening cards at the challenge's count in Fajr and Maghrib
  /// ("3 is 3, 7 is 7"), and lets Istighfar and Durood count past their
  /// target ([dhikrNoCapKey]). Run on join and when the app starts for a
  /// user who joined (builds up to 4110 joined without tags). Safe to run
  /// again. Returns the tagged cards by key.
  ///
  /// While the challenge runs (up to its last day), a card the user removed
  /// comes back (the owner, 2026-12-11: a removed card stopped counting):
  /// made again the way join makes it, with the removed card's counts moved
  /// in ([challengeRemovedCards]).
  Future<Map<String, TrackerItem>> tagCards(
    AppLocalizations l10n,
    AmalChallenge challenge, {
    DateTime? today,
  }) async {
    var items = await _tracker.getItems(TrackerSection.dhikr);
    var choice = challengeCardChoice(
      challenge: challenge,
      dhikrItems: items,
      states: await states(l10n, challenge),
    );
    final now = today ?? DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    var removed = const <String, TrackerItem>{};
    if (!day.isAfter(challenge.lastDay)) {
      removed = challengeRemovedCards(
        challenge: challenge,
        liveItems: items,
        removedItems: await _tracker.getRemovedDhikrItems(),
      );
      final missing = [
        for (final (dhikr, amal) in challengeAmalItems(l10n, challenge))
          if (!choice.containsKey(dhikr.key)) amal,
      ];
      if (missing.isNotEmpty) {
        await _amalSet.apply(missing, pageItemsOnly: true);
        items = await _tracker.getItems(TrackerSection.dhikr);
        choice = challengeCardChoice(
          challenge: challenge,
          dhikrItems: items,
          states: await states(l10n, challenge),
        );
      }
      for (final entry in removed.entries) {
        final into = choice[entry.key];
        if (into == null || into.id == entry.value.id) continue;
        await _tracker.mergeDhikrItemInto(
          fromItemId: entry.value.id,
          intoItemId: into.id,
        );
      }
    }
    final chosenIds = {for (final item in choice.values) item.id};
    for (final item in items) {
      if (!chosenIds.contains(item.id) &&
          challengeCardKey(item, challenge) != null) {
        await _tracker.setItemMetadataValues(item.id, {
          challengeTagKey: null,
          challengeDhikrTagKey: null,
          dhikrNoCapKey: null,
        });
      }
    }
    for (final dhikr in challenge.dhikr) {
      final item = choice[dhikr.key];
      if (item == null) continue;
      await _tracker.setItemMetadataValues(item.id, {
        challengeTagKey: challenge.id,
        challengeDhikrTagKey: dhikr.key,
        dhikrNoCapKey: dhikr.anyTime ? true : null,
      });
      if (dhikr.anyTime) {
        await _tracker.raiseDhikrDayTargetMinimum(
          item.id,
          dhikr.dayTarget.toDouble(),
        );
        continue;
      }
      final has = RoutineTimeKey.listFromValue(item.routineSlot);
      final needed = [
        for (final slot in dhikr.slots) RoutineTimeKey.builtin(slot),
      ];
      if (!needed.every(has.contains)) {
        await _tracker.setItemTimeKeys(
          trackerItemId: item.id,
          keys: [
            ...has,
            for (final key in needed)
              if (!has.contains(key)) key,
          ],
        );
      }
      await _tracker.setDhikrPerTime(item.id, dhikr.perTime.toDouble());
    }
    return choice;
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
    niyamahChallenge.id == id ? niyamahChallenge : null;

/// Tags the challenge's cards once per app run for a user who joined
/// ([AmalChallengeCards.tagCards]; builds up to 4110 joined without tags).
/// Watched by `challengeDayReporterProvider`.
final challengeCardTaggerProvider = FutureProvider.family<void, String>((
  ref,
  id,
) async {
  final challenge = _challengeById(id);
  if (challenge == null || kChallengePreview) return;
  await ref
      .read(amalChallengeServiceProvider)
      .tagCards(lookupAppLocalizations(const Locale('bn')), challenge);
  await refreshChallengeReminders(ref);
});

/// After the challenge's cards are made or tagged: the Durood/Istighfar
/// reminders point at them and their day target is the reminders' plan
/// for the rest of today (at least 100) at once, not only after the first
/// "পড়েছি" (the owner, 2026-12-11). Never throws.
Future<void> refreshChallengeReminders(Ref ref) async {
  try {
    await ref.read(dhikrIntervalServiceProvider).pushToNative();
  } catch (_) {}
}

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

/// The challenge's days so far (up to today), from the dhikr logs.
final challengeDaysProvider =
    Provider.family<AsyncValue<List<ChallengeDay>>, String>((ref, id) {
      final challenge = _challengeById(id);
      if (challenge == null) return const AsyncValue.data([]);
      if (kChallengePreview) {
        return AsyncValue.data(challengePreviewDays(challenge));
      }
      final today = ref.watch(todayDateProvider);
      final logs = ref.watch(_challengeDhikrLogsProvider(id));
      final items = ref.watch(_challengeDhikrItemsProvider);
      if (logs.hasError) return AsyncValue.error(logs.error!, logs.stackTrace!);
      final logList = logs.value;
      final itemList = items.value;
      if (logList == null || itemList == null) {
        return const AsyncValue.loading();
      }
      return AsyncValue.data(
        challengeDays(
          challenge: challenge,
          today: today,
          logs: logList,
          items: itemList,
        ),
      );
    });

/// Pure part of [challengeDaysProvider] (tested). Only the challenge's
/// own cards count ([challengeCards]: tagged on join, not by name), each
/// within the rules ([challengeLogCount]).
List<ChallengeDay> challengeDays({
  required AmalChallenge challenge,
  required DateTime today,
  required List<DhikrLog> logs,
  required List<TrackerItem> items,
}) {
  final cards = challengeCards(items, challenge);
  final dhikrOfItem = {
    for (final entry in cards.entries)
      entry.value.id: challenge.dhikr.firstWhere((d) => d.key == entry.key),
  };
  final days = <ChallengeDay>[];
  for (var index = 0; index < challenge.days; index++) {
    final date = challenge.dayAt(index);
    if (date.isAfter(today)) break;
    final counts = <String, int>{};
    for (final log in logs) {
      if (!_sameDay(log.logDate, date)) continue;
      final dhikr = dhikrOfItem[log.trackerItemId];
      if (dhikr == null) continue;
      counts[dhikr.key] = challengeLogCount(dhikr, log);
    }
    days.add(
      ChallengeDay(date: date, dhikrCounts: counts, challenge: challenge),
    );
  }
  return days;
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
