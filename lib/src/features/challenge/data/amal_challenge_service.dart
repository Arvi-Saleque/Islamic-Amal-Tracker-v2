import 'dart:convert';

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/routine_time_key.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../prayer/data/prayer_repository.dart';
import '../../prayer/domain/prayer_gender.dart';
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
    // Challenge 2: what a dhikr the user already had looked like, so it can
    // go back if they do not keep it after the challenge.
    if (challenge.grouped) {
      for (final (_, amal) in pairs) {
        final item = before[amal.key]?.$2;
        if (item != null) await _rememberBefore(item, challenge);
      }
    }
    await _amalSet.apply([
      ...items,
      // Challenge 2 has its own miswak, one amal per prayer time.
      if (!challenge.grouped) ...challengeExtraAmalItems(l10n),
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
    if (challenge.grouped) {
      // A dhikr card the challenge made: put away if not kept after it.
      final after = await _amalSet.states(items, pageItemsOnly: true);
      for (final (_, amal) in pairs) {
        if (before[amal.key]?.$2 != null) continue;
        final made = after[amal.key]?.$2;
        if (made == null) continue;
        await _tracker.setItemMetadataValues(made.id, {
          challengeMadeKey: challenge.id,
        });
      }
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

  /// Keeps [item]'s target, times and metadata from before [challenge]
  /// ([challengeBeforeKey]); a copy already kept for it stays.
  Future<void> _rememberBefore(
    TrackerItem item,
    AmalChallenge challenge,
  ) async {
    final metadata = _decodeItemMetadata(item.metadataJson);
    final kept = metadata[challengeBeforeKey];
    if (kept is Map && kept['id'] == challenge.id) return;
    if (metadata[challengeMadeKey] == challenge.id) return;
    metadata.remove(challengeBeforeKey);
    await _tracker.setItemMetadataValues(item.id, {
      challengeBeforeKey: {
        'id': challenge.id,
        'target_value': item.targetValue,
        'session_target': item.sessionTarget,
        'routine_slot': item.routineSlot,
        'metadata': metadata.isEmpty ? null : jsonEncode(metadata),
      },
    });
  }
}

Map<String, dynamic> _decodeItemMetadata(String? json) {
  if (json == null || json.trim().isEmpty) return <String, dynamic>{};
  try {
    final decoded = jsonDecode(json);
    if (decoded is Map<String, dynamic>) return decoded;
  } catch (_) {}
  return <String, dynamic>{};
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

AmalChallenge? _challengeById(String id) => amalChallengeById(id);

/// Tags the challenge's cards once per app run for a user who joined
/// ([AmalChallengeCards.tagCards]; builds up to 4110 joined without tags).
/// Watched by `challengeDayReporterProvider`.
final challengeCardTaggerProvider = FutureProvider.family<void, String>((
  ref,
  id,
) async {
  final challenge = _challengeById(id);
  if (challenge == null || kChallengePreview) return;
  final l10n = lookupAppLocalizations(const Locale('bn'));
  final service = ref.read(amalChallengeServiceProvider);
  await service.tagCards(l10n, challenge);
  if (challenge.grouped) {
    final group = await ref.read(challengeGroupProvider(id).future);
    if (group != null) {
      await service.ensureChallengeTwoItems(l10n, challenge, group);
    }
  }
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
      if (challenge.grouped) {
        return ref.watch(_challengeTwoDaysProvider(id));
      }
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

/// The synced setting with the group (brother / sister) of a challenge
/// that has groups.
String challengeGroupSettingKey(AmalChallenge challenge) =>
    'challenge.${challenge.id}.group';

/// The group chosen on join, or null.
final challengeGroupProvider = StreamProvider.family<ChallengeGroup?, String>((
  ref,
  challengeId,
) {
  return ref
      .watch(settingsRepositoryProvider)
      .watchSettingValue('challenge.$challengeId.group')
      .map(challengeGroupFromValue);
});

String _waqtDuaTitle(AppLocalizations l10n, RoutineSlot slot) => switch (slot) {
  RoutineSlot.afterFajr => l10n.challengeWaqtDuaFajr,
  RoutineSlot.afterDhuhr => l10n.challengeWaqtDuaDhuhr,
  RoutineSlot.afterAsr => l10n.challengeWaqtDuaAsr,
  RoutineSlot.afterMaghrib => l10n.challengeWaqtDuaMaghrib,
  _ => l10n.challengeWaqtDuaIsha,
};

String _miswakTitle(AppLocalizations l10n, RoutineSlot slot) => switch (slot) {
  RoutineSlot.afterFajr => l10n.presetMiswakFajr,
  RoutineSlot.afterDhuhr => l10n.presetMiswakDhuhr,
  RoutineSlot.afterAsr => l10n.presetMiswakAsr,
  RoutineSlot.afterMaghrib => l10n.presetMiswakMaghrib,
  _ => l10n.presetMiswakIsha,
};

/// Challenge 2's items besides its dhikr, by tag key: miswak at each of
/// the five prayers (its own amal each, so each time's tick is its own),
/// the Quran minutes, and for a sister the Quran listening minutes and her
/// own dua and dhikr at each prayer time (one count = ten minutes).
List<(String, RoutineAmalItem)> challengeTwoExtraItems(
  AppLocalizations l10n,
  ChallengeGroup group,
) => [
  for (final entry in challengeMiswakKeys.entries)
    (
      entry.value,
      RoutineAmalItem(
        key: entry.value,
        section: TrackerSection.dailyAmal,
        title: _miswakTitle(l10n, entry.key),
        categoryName: 'Miswak',
        categoryCreateName: l10n.presetCategoryMiswak,
        iconKey: 'checklist',
        slots: [entry.key],
      ),
    ),
  (
    challengeQuranKey,
    RoutineAmalItem(
      key: 'challenge_quran_minutes',
      section: TrackerSection.reading,
      title: l10n.challengeQuranItemTitle,
      categoryName: 'Quran',
      categoryCreateName: l10n.quran,
      iconKey: 'menu_book',
      targetValue: 5,
      unit: 'minutes',
      slots: const [],
    ),
  ),
  if (group == ChallengeGroup.sister) ...[
    (
      challengeQuranListenKey,
      RoutineAmalItem(
        key: 'challenge_quran_listen',
        section: TrackerSection.reading,
        title: l10n.presetListenQuranRecitation,
        categoryName: 'Quran',
        categoryCreateName: l10n.quran,
        iconKey: 'headphones',
        targetValue: 10,
        unit: 'minutes',
        slots: const [],
      ),
    ),
    for (final entry in challengeWaqtDuaKeys.entries)
      (
        entry.value,
        RoutineAmalItem(
          key: 'challenge_${entry.value}',
          section: TrackerSection.dailyAmal,
          title: _waqtDuaTitle(l10n, entry.key),
          categoryName: 'Dua',
          categoryCreateName: l10n.presetCategoryDua,
          iconKey: 'favorite',
          slots: [entry.key],
        ),
      ),
  ],
];

/// The item tagged with [challenge]'s extra key [key] (challenge 2's
/// miswak, Quran and dua items), oldest first.
Map<String, TrackerItem> challengeExtraItems(
  Iterable<TrackerItem> items,
  AmalChallenge challenge,
) {
  final result = <String, TrackerItem>{};
  final sorted = [
    for (final item in items)
      if (item.deletedAt == null && !item.isArchived) item,
  ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  for (final item in sorted) {
    final key = challengeTagOf(item, challenge);
    if (key != null && !challenge.dhikr.any((dhikr) => dhikr.key == key)) {
      result.putIfAbsent(key, () => item);
    }
  }
  return result;
}

extension AmalChallengeGroups on AmalChallengeService {
  /// Joins a challenge with groups: its dhikr as [join] adds them, then the
  /// group's other items ([challengeTwoExtraItems]), each tagged; records
  /// the group. The user's one "মিসওয়াক ব্যবহার" amal (five times, one
  /// tick a day) is put away for the five per-prayer ones and tagged, so it
  /// can come back after the challenge. Safe to run again.
  Future<void> joinWithGroup(
    AppLocalizations l10n,
    AmalChallenge challenge,
    DateTime today,
    ChallengeGroup group,
  ) async {
    await _settings.setSettingValue(
      challengeGroupSettingKey(challenge),
      group.value,
    );
    await ensureChallengeTwoItems(l10n, challenge, group);
    await join(l10n, challenge, today);
  }

  /// The tester account only (see [isChallengeTester]): moves a joined
  /// user to [group] (the server join comes first, 0093 lets the tester
  /// change at any time). The new group's items are made or tagged; the
  /// other group's stay, they just stop counting.
  Future<void> changeGroup(
    AppLocalizations l10n,
    AmalChallenge challenge,
    ChallengeGroup group,
  ) async {
    await _settings.setSettingValue(
      challengeGroupSettingKey(challenge),
      group.value,
    );
    await ensureChallengeTwoItems(l10n, challenge, group);
  }

  /// The tester account only: forgets the join and the group on the phone
  /// (the server side is `ChallengeServer.resetMine`), so the Home card
  /// asks to join again. Items, ticks and prayer marks stay: they are the
  /// app's own data, and joining again uses the same items.
  Future<void> resetJoin(AmalChallenge challenge) async {
    await _settings.clearSettingValuesAtomic([
      challengeGroupSettingKey(challenge),
      challengeSettingKey(challenge),
      challengeIntroSettingKey(challenge),
    ]);
  }

  /// The day sheet's three-line intro was read ("বুঝেছি").
  Future<void> markIntroSeen(AmalChallenge challenge) =>
      _settings.setSettingValue(challengeIntroSettingKey(challenge), 'seen');

  /// The join page's last step: for each of [group]'s parts, whether the
  /// app already has what counts it (true: "আগে থেকেই আছে") or joining
  /// adds it ("যোগ হবে"). Prayers are counted from the prayer page, so
  /// they are always there; the miswak and a sister's dua need all five.
  Future<Map<String, bool>> joinStates(
    AppLocalizations l10n,
    AmalChallenge challenge,
    ChallengeGroup group,
  ) async {
    final items = [
      ...await _tracker.getItems(TrackerSection.dailyAmal),
      ...await _tracker.getItems(TrackerSection.dhikr),
      ...await _tracker.getItems(TrackerSection.reading),
    ];
    final tagged = challengeExtraItems(items, challenge);
    final dhikrStates = await states(l10n, challenge);
    final extras = challengeTwoExtraItems(l10n, group);
    final extraStates = await _amalSet.states([
      for (final (_, amal) in extras) amal,
    ], pageItemsOnly: true);
    final miswakKeys = challengeMiswakKeys.values.toSet();
    final present = <String, bool>{
      for (final (key, amal) in extras)
        key:
            tagged.containsKey(key) ||
            (miswakKeys.contains(key) && extraStates[amal.key]?.$2 != null),
    };
    return {
      for (final dhikr in challenge.dhikr)
        dhikr.key:
            (dhikrStates[dhikr.key]?.$1 ?? RoutineAmalState.missing) !=
            RoutineAmalState.missing,
      'miswak': miswakKeys.every((key) => present[key] ?? false),
      'fard': true,
      'jamaat': true,
      'waqt': challengeWaqtDuaKeys.values.every((key) => present[key] ?? false),
      challengeQuranKey: present[challengeQuranKey] ?? false,
    };
  }

  /// Makes or tags the group's extra items. Returns them by tag key.
  Future<Map<String, TrackerItem>> ensureChallengeTwoItems(
    AppLocalizations l10n,
    AmalChallenge challenge,
    ChallengeGroup group,
  ) async {
    Future<List<TrackerItem>> all() async => [
      ...await _tracker.getItems(TrackerSection.dailyAmal),
      ...await _tracker.getItems(TrackerSection.dhikr),
      ...await _tracker.getItems(TrackerSection.reading),
    ];
    var items = await all();
    final tagged = challengeExtraItems(items, challenge);
    final extras = challengeTwoExtraItems(l10n, group);
    final miswakKeys = challengeMiswakKeys.values.toSet();
    final states = await _amalSet.states([
      for (final (_, amal) in extras) amal,
    ], pageItemsOnly: true);
    for (final (key, amal) in extras) {
      if (tagged.containsKey(key)) continue;
      // An item the user already has (the five miswak amal of the amal
      // page's older preset): it is tagged and gets its time.
      final existing = states[amal.key]?.$2;
      if (existing != null && miswakKeys.contains(key)) {
        await _amalSet.apply([amal], pageItemsOnly: true);
        await _tracker.setItemMetadataValues(existing.id, {
          challengeTagKey: challenge.id,
          challengeDhikrTagKey: key,
        });
        continue;
      }
      final categoryId = await _amalSet.categoryIdFor(amal);
      final itemId = await _tracker.createTrackerItem(
        section: amal.section,
        categoryId: categoryId,
        title: amal.title,
        trackerType: amal.trackerType,
        targetValue: amal.targetValue,
        unit: amal.unit,
        iconKey: amal.iconKey,
        colorToken: amal.colorToken,
        metadataJson: jsonEncode({
          challengeTagKey: challenge.id,
          challengeDhikrTagKey: key,
          challengeMadeKey: challenge.id,
        }),
      );
      if (amal.slots.isNotEmpty) {
        await _tracker.setItemTimeKeys(
          trackerItemId: itemId,
          keys: [for (final slot in amal.slots) RoutineTimeKey.builtin(slot)],
        );
      }
      if (amal.section == TrackerSection.dhikr) {
        await _tracker.setDhikrPerTime(itemId, 1);
      }
    }
    // The old dhikr card of a sister's dua (4123, 4124): the five amal
    // count now, so it is untagged and put away.
    items = await all();
    for (final item in items) {
      if (item.deletedAt != null || item.isArchived) continue;
      if (challengeTagOf(item, challenge) != challengeWaqtDuaKey) continue;
      await _tracker.setItemMetadataValues(item.id, {
        challengeTagKey: null,
        challengeDhikrTagKey: null,
      });
      await _tracker.archiveTrackerItem(item.id);
    }
    // The one-a-day miswak amal: put away while the five count.
    items = await all();
    for (final item in items) {
      if (item.deletedAt != null || item.isArchived) continue;
      if (item.section != TrackerSection.dailyAmal.value) continue;
      if (routineAmalTitleKey(TrackerSection.dailyAmal, item.title) !=
          'use_miswak') {
        continue;
      }
      await _tracker.setItemMetadataValues(item.id, {
        challengeSetAsideKey: challenge.id,
      });
      await _tracker.archiveTrackerItem(item.id);
      // Remembered, so a one-a-day miswak comes back if the five are not
      // kept after the challenge.
      await _settings.setSettingValue(
        challengeMiswakSetAsideSettingKey(challenge),
        '1',
      );
    }
    return challengeExtraItems(await all(), challenge);
  }
}

final _challengePrayerLogsProvider =
    StreamProvider.family<List<PrayerLog>, String>((ref, id) {
      final challenge = _challengeById(id)!;
      return ref
          .watch(prayerRepositoryProvider)
          .watchPrayerLogsBetween(challenge.start, challenge.lastDay);
    });

final _challengeAmalLogsProvider =
    StreamProvider.family<List<DailyAmalLog>, String>((ref, id) {
      final challenge = _challengeById(id)!;
      return ref
          .watch(trackerRepositoryProvider)
          .watchDailyAmalLogsBetween(challenge.start, challenge.lastDay);
    });

final _challengeReadingLogsProvider =
    StreamProvider.family<List<ReadingLog>, String>((ref, id) {
      final challenge = _challengeById(id)!;
      return ref
          .watch(trackerRepositoryProvider)
          .watchReadingLogsBetween(challenge.start, challenge.lastDay);
    });

final _challengeAmalItemsProvider = StreamProvider<List<TrackerItem>>((ref) {
  return ref
      .watch(trackerRepositoryProvider)
      .watchItems(TrackerSection.dailyAmal);
});

final _challengeReadingItemsProvider = StreamProvider<List<TrackerItem>>((ref) {
  return ref
      .watch(trackerRepositoryProvider)
      .watchItems(TrackerSection.reading);
});

final _challengeTwoDaysProvider =
    Provider.family<AsyncValue<List<ChallengeDay>>, String>((ref, id) {
      final challenge = _challengeById(id)!;
      final today = ref.watch(todayDateProvider);
      final group = ref.watch(challengeGroupProvider(id));
      final sources = [
        ref.watch(_challengeDhikrLogsProvider(id)),
        ref.watch(_challengePrayerLogsProvider(id)),
        ref.watch(_challengeAmalLogsProvider(id)),
        ref.watch(_challengeReadingLogsProvider(id)),
        ref.watch(_challengeDhikrItemsProvider),
        ref.watch(_challengeAmalItemsProvider),
        ref.watch(_challengeReadingItemsProvider),
        group,
      ];
      for (final source in sources) {
        if (source.hasError) {
          return AsyncValue.error(source.error!, source.stackTrace!);
        }
        if (!source.hasValue) return const AsyncValue.loading();
      }
      return AsyncValue.data(
        challengeTwoDays(
          challenge: challenge,
          group: group.value,
          today: today,
          dhikrLogs: ref.watch(_challengeDhikrLogsProvider(id)).value!,
          prayerLogs: ref.watch(_challengePrayerLogsProvider(id)).value!,
          amalLogs: ref.watch(_challengeAmalLogsProvider(id)).value!,
          readingLogs: ref.watch(_challengeReadingLogsProvider(id)).value!,
          items: [
            ...ref.watch(_challengeDhikrItemsProvider).value!,
            ...ref.watch(_challengeAmalItemsProvider).value!,
            ...ref.watch(_challengeReadingItemsProvider).value!,
          ],
        ),
      );
    });

/// Challenge 2's days counted as if it had started [daysBack] days before
/// today, from today's logs only (the tester's views; nothing is sent: the
/// day reporter reads [challengeDaysProvider], never this).
AsyncValue<(AmalChallenge, List<ChallengeDay>)?> _shiftedTwoDays(
  Ref ref,
  String id,
  int daysBack,
) {
  final real = _challengeById(id);
  if (real == null || !real.grouped) return const AsyncValue.data(null);
  final today = ref.watch(todayDateProvider);
  final shifted = challengeShiftedStart(real, today, daysBack: daysBack);
  final group = ref.watch(challengeGroupProvider(id));
  final sources = [
    ref.watch(_previewDhikrLogsProvider(today)),
    ref.watch(_previewPrayerLogsProvider(today)),
    ref.watch(_previewAmalLogsProvider(today)),
    ref.watch(_previewReadingLogsProvider(today)),
    ref.watch(_challengeDhikrItemsProvider),
    ref.watch(_challengeAmalItemsProvider),
    ref.watch(_challengeReadingItemsProvider),
    group,
  ];
  for (final source in sources) {
    if (source.hasError) {
      return AsyncValue.error(source.error!, source.stackTrace!);
    }
    if (!source.hasValue) return const AsyncValue.loading();
  }
  final days = challengeTwoDays(
    challenge: shifted,
    group: group.value,
    today: today,
    dhikrLogs: ref.watch(_previewDhikrLogsProvider(today)).value!,
    prayerLogs: ref.watch(_previewPrayerLogsProvider(today)).value!,
    amalLogs: ref.watch(_previewAmalLogsProvider(today)).value!,
    readingLogs: ref.watch(_previewReadingLogsProvider(today)).value!,
    items: [
      ...ref.watch(_challengeDhikrItemsProvider).value!,
      ...ref.watch(_challengeAmalItemsProvider).value!,
      ...ref.watch(_challengeReadingItemsProvider).value!,
    ],
  );
  return AsyncValue.data((shifted, days));
}

/// [real] as if it had started [daysBack] days before [today].
AmalChallenge challengeShiftedStart(
  AmalChallenge real,
  DateTime today, {
  int daysBack = 0,
}) => AmalChallenge(
  id: real.id,
  start: DateTime(today.year, today.month, today.day - daysBack),
  days: real.days,
  dhikr: real.dhikr,
  groupParts: real.groupParts,
);

/// The tester's preview only (`challenge_tester_preview.dart`): today's
/// real counts as if the challenge had started two days ago (so today is
/// day 3), for the screens that show only while it runs.
final challengeTwoPreviewDayProvider =
    Provider.family<AsyncValue<(AmalChallenge, ChallengeDay)?>, String>((
      ref,
      id,
    ) {
      final today = ref.watch(todayDateProvider);
      final shifted = _shiftedTwoDays(ref, id, 2);
      if (!shifted.hasValue) {
        return shifted.hasError
            ? AsyncValue.error(shifted.error!, shifted.stackTrace!)
            : const AsyncValue.loading();
      }
      final value = shifted.value;
      if (value == null) return const AsyncValue.data(null);
      final day = value.$2
          .where((day) => day.date.isAtSameMomentAs(today))
          .firstOrNull;
      return AsyncValue.data(day == null ? null : (value.$1, day));
    });

/// The tester's "see it as users will" switch (Settings, tester account
/// only; the owner, 2026-12-26): while on, and only before challenge 2
/// starts, the Home card, the day sheet, the record and the board show it
/// as if it had started today (day 1), with today's real ticks. Kept in
/// memory only: it is off again when the app restarts, and nothing of it
/// is saved or sent.
class ChallengeLiveViewController extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool on) => state = on;
}

final challengeLiveViewProvider =
    NotifierProvider<ChallengeLiveViewController, bool>(
      ChallengeLiveViewController.new,
    );

/// Whether [real] is shown as started today on [today] ([on] is the
/// tester's switch).
bool challengeLiveViewApplies(
  AmalChallenge real,
  DateTime today, {
  required bool on,
}) => on && real.grouped && today.isBefore(real.start);

/// The join page's list as someone new sees it: every part "যোগ হবে"
/// except the prayers, which the prayer page always counts.
Map<String, bool> challengeJoinStatesAsNew(Map<String, bool> states) => {
  for (final entry in states.entries)
    entry.key: entry.key == 'fard' || entry.key == 'jamaat',
};

/// The challenge as the screens show it: [real], or while the tester's
/// switch applies, [real] started today.
final challengeShownProvider = Provider.family<AmalChallenge?, String>((
  ref,
  id,
) {
  final real = _challengeById(id);
  if (real == null) return null;
  final today = ref.watch(todayDateProvider);
  return challengeLiveViewApplies(
        real,
        today,
        on: ref.watch(challengeLiveViewProvider),
      )
      ? challengeShiftedStart(real, today)
      : real;
});

/// The days the screens show: [challengeDaysProvider], or while the
/// tester's switch applies, today as day 1. The day reporter never reads
/// this.
final challengeShownDaysProvider =
    Provider.family<AsyncValue<List<ChallengeDay>>, String>((ref, id) {
      final real = _challengeById(id);
      if (real == null) return const AsyncValue.data([]);
      final today = ref.watch(todayDateProvider);
      if (!challengeLiveViewApplies(
        real,
        today,
        on: ref.watch(challengeLiveViewProvider),
      )) {
        return ref.watch(challengeDaysProvider(id));
      }
      final shifted = _shiftedTwoDays(ref, id, 0);
      if (shifted.hasError) {
        return AsyncValue.error(shifted.error!, shifted.stackTrace!);
      }
      if (!shifted.hasValue) return const AsyncValue.loading();
      return AsyncValue.data(shifted.value?.$2 ?? const []);
    });

/// The preview's own logs: today only (the challenge's are its 7 days).
final _previewDhikrLogsProvider =
    StreamProvider.family<List<DhikrLog>, DateTime>(
      (ref, today) => ref
          .watch(trackerRepositoryProvider)
          .watchDhikrLogsBetween(today, today),
    );

final _previewPrayerLogsProvider =
    StreamProvider.family<List<PrayerLog>, DateTime>(
      (ref, today) => ref
          .watch(prayerRepositoryProvider)
          .watchPrayerLogsBetween(today, today),
    );

final _previewAmalLogsProvider =
    StreamProvider.family<List<DailyAmalLog>, DateTime>(
      (ref, today) => ref
          .watch(trackerRepositoryProvider)
          .watchDailyAmalLogsBetween(today, today),
    );

final _previewReadingLogsProvider =
    StreamProvider.family<List<ReadingLog>, DateTime>(
      (ref, today) => ref
          .watch(trackerRepositoryProvider)
          .watchReadingLogsBetween(today, today),
    );

const _waqtPrayerNames = {
  RoutineSlot.afterFajr: 'fajr',
  RoutineSlot.afterDhuhr: 'dhuhr',
  RoutineSlot.afterAsr: 'asr',
  RoutineSlot.afterMaghrib: 'maghrib',
  RoutineSlot.afterIsha: 'isha',
};

/// The prayer log name of a challenge 2 row's time.
String challengeWaqtPrayerName(RoutineSlot slot) => _waqtPrayerNames[slot]!;

/// Pure: challenge 2's days so far (up to today) with every part's count.
/// Only the challenge's own (tagged) items count. A sister's prayer time
/// counts when she prayed or did that time's dua and dhikr; the server
/// gets only that one count ("waqt"), never which of the two.
List<ChallengeDay> challengeTwoDays({
  required AmalChallenge challenge,
  required ChallengeGroup? group,
  required DateTime today,
  required List<DhikrLog> dhikrLogs,
  required List<PrayerLog> prayerLogs,
  required List<DailyAmalLog> amalLogs,
  required List<ReadingLog> readingLogs,
  required List<TrackerItem> items,
}) {
  final base = challengeDays(
    challenge: challenge,
    today: today,
    logs: dhikrLogs,
    items: items,
  );
  final extras = challengeExtraItems(items, challenge);
  return [
    for (final day in base)
      ChallengeDay(
        date: day.date,
        challenge: challenge,
        group: group,
        dhikrCounts: {
          ...day.dhikrCounts,
          ...challengeTwoOtherCounts(
            date: day.date,
            extras: extras,
            dhikrLogs: dhikrLogs,
            prayerLogs: prayerLogs,
            amalLogs: amalLogs,
            readingLogs: readingLogs,
          ),
        },
      ),
  ];
}

/// Pure: one day's counts of challenge 2's parts besides its dhikr.
Map<String, int> challengeTwoOtherCounts({
  required DateTime date,
  required Map<String, TrackerItem> extras,
  required List<DhikrLog> dhikrLogs,
  required List<PrayerLog> prayerLogs,
  required List<DailyAmalLog> amalLogs,
  required List<ReadingLog> readingLogs,
}) {
  final prayed = <String, PrayerLog>{};
  for (final log in prayerLogs) {
    if (!_sameDay(log.prayerDate, date)) continue;
    if (log.fardStatus != FardStatus.prayed.value) continue;
    prayed[log.prayerName] = log;
  }
  var fard = 0;
  var jamaat = 0;
  for (final name in _waqtPrayerNames.values) {
    final log = prayed[name];
    if (log == null) continue;
    fard++;
    if (isCongregationStatus(log.jamaatStatus)) jamaat++;
  }

  bool amalDone(String key) {
    final item = extras[key];
    if (item == null) return false;
    return amalLogs.any(
      (log) =>
          log.trackerItemId == item.id &&
          _sameDay(log.logDate, date) &&
          log.isCompleted,
    );
  }

  var miswak = 0;
  for (final key in challengeMiswakKeys.values) {
    if (amalDone(key)) miswak++;
  }

  // A sister's prayer time counts once: prayed OR its dua and dhikr.
  var waqt = 0;
  for (final entry in _waqtPrayerNames.entries) {
    final dua = challengeWaqtDuaKeys[entry.key];
    if (prayed.containsKey(entry.value) || (dua != null && amalDone(dua))) {
      waqt++;
    }
  }

  int minutesOf(String key) {
    final item = extras[key];
    if (item == null) return 0;
    var minutes = 0.0;
    for (final log in readingLogs) {
      if (log.trackerItemId == item.id && _sameDay(log.logDate, date)) {
        minutes += log.completedValue;
      }
    }
    return minutes < 0 ? 0 : minutes.floor();
  }

  return {
    'fard': fard,
    'jamaat': jamaat,
    'waqt': waqt,
    'miswak': miswak,
    challengeQuranKey: minutesOf(challengeQuranKey),
    challengeQuranListenKey: minutesOf(challengeQuranListenKey),
  };
}

/// Challenge 2's extra items (miswak, Quran, a sister's dua) by tag key.
final challengeTwoItemsProvider =
    Provider.family<AsyncValue<Map<String, TrackerItem>>, String>((ref, id) {
      final challenge = _challengeById(id);
      if (challenge == null) return const AsyncValue.data({});
      final sources = [
        ref.watch(_challengeDhikrItemsProvider),
        ref.watch(_challengeAmalItemsProvider),
        ref.watch(_challengeReadingItemsProvider),
      ];
      for (final source in sources) {
        if (source.hasError) {
          return AsyncValue.error(source.error!, source.stackTrace!);
        }
        if (!source.hasValue) return const AsyncValue.loading();
      }
      return AsyncValue.data(
        challengeExtraItems([
          for (final source in sources) ...source.value!,
        ], challenge),
      );
    });

/// The synced setting that records the end screen's answer: "saved" once
/// the user chose which amal to keep, "later" when they closed it.
/// Set once the day sheet's first-time intro was read.
String challengeIntroSettingKey(AmalChallenge challenge) =>
    'challenge.${challenge.id}.intro';

/// Whether the day sheet's first-time intro was read.
final challengeIntroSeenProvider = StreamProvider.family<bool, String>((
  ref,
  challengeId,
) {
  return ref
      .watch(settingsRepositoryProvider)
      .watchSettingValue('challenge.$challengeId.intro')
      .map((value) => value != null && value.isNotEmpty);
});

String challengeHabitsSettingKey(AmalChallenge challenge) =>
    'challenge.${challenge.id}.habits';

/// [challengeHabitsSettingKey]'s values.
const challengeHabitsSaved = 'saved';
const challengeHabitsLater = 'later';

/// Set when challenge 2 put away the user's one-a-day miswak amal.
String challengeMiswakSetAsideSettingKey(AmalChallenge challenge) =>
    'challenge.${challenge.id}.miswak_set_aside';

/// The end screen's answer ([challengeHabitsSettingKey]), or null.
final challengeHabitsStateProvider = StreamProvider.family<String?, String>((
  ref,
  challengeId,
) {
  return ref
      .watch(settingsRepositoryProvider)
      .watchSettingValue('challenge.$challengeId.habits')
      .map((value) => value == null || value.isEmpty ? null : value);
});

/// Pure: what to do with one challenge item the user did not keep: put it
/// away when the challenge made it, put its old target and times back
/// when it was theirs before (the kept copy, [challengeBeforeKey]), or
/// leave it (theirs, no copy kept).
sealed class ChallengeDropAction {
  const ChallengeDropAction();
}

class ChallengeDropArchive extends ChallengeDropAction {
  const ChallengeDropArchive();
}

class ChallengeDropRestore extends ChallengeDropAction {
  const ChallengeDropRestore({
    required this.targetValue,
    required this.sessionTarget,
    required this.routineSlot,
    required this.metadataJson,
  });

  final double? targetValue;
  final double? sessionTarget;
  final String? routineSlot;
  final String? metadataJson;
}

class ChallengeDropLeave extends ChallengeDropAction {
  const ChallengeDropLeave();
}

/// See [ChallengeDropAction]. A restored item keeps its challenge tags, so
/// the challenge's past days still count it.
ChallengeDropAction challengeDropAction(
  TrackerItem item,
  AmalChallenge challenge,
) {
  final metadata = _decodeItemMetadata(item.metadataJson);
  if (metadata[challengeMadeKey] == challenge.id) {
    return const ChallengeDropArchive();
  }
  final kept = metadata[challengeBeforeKey];
  if (kept is! Map || kept['id'] != challenge.id) {
    return const ChallengeDropLeave();
  }
  final old = _decodeItemMetadata(kept['metadata'] as String?)
    ..remove(challengeBeforeKey);
  for (final key in [challengeTagKey, challengeDhikrTagKey]) {
    final value = metadata[key];
    if (value == null) {
      old.remove(key);
    } else {
      old[key] = value;
    }
  }
  double? number(Object? value) => value is num ? value.toDouble() : null;
  return ChallengeDropRestore(
    targetValue: number(kept['target_value']),
    sessionTarget: number(kept['session_target']),
    routineSlot: kept['routine_slot'] as String?,
    metadataJson: old.isEmpty ? null : jsonEncode(old),
  );
}

extension AmalChallengeHabits on AmalChallengeService {
  /// The end screen's "আমার দৈনিক রুটিনে রাখুন" (the owner, 2026-12-25):
  /// the amal in [keep] stay in the daily routine as they are. Of the
  /// rest, an item the challenge made is put away, an item the user had
  /// before gets its old target and times back ([challengeDropAction]);
  /// nothing the user had before is put away, and no log is touched. If
  /// miswak is not kept and the challenge had put away the one-a-day
  /// miswak amal, that amal is made again. The answer is saved first, so
  /// the day reporter stops before any item changes (a put-away item
  /// would count zero on the past days).
  Future<void> keepHabits(
    AppLocalizations l10n,
    AmalChallenge challenge,
    ChallengeGroup group,
    Set<ChallengeHabit> keep,
  ) async {
    await _settings.setSettingValue(
      challengeHabitsSettingKey(challenge),
      challengeHabitsSaved,
    );
    final dhikrItems = await _tracker.getItems(TrackerSection.dhikr);
    final all = [
      ...dhikrItems,
      ...await _tracker.getItems(TrackerSection.dailyAmal),
      ...await _tracker.getItems(TrackerSection.reading),
    ];
    final cards = challengeCards(dhikrItems, challenge);
    final extras = challengeExtraItems(all, challenge);
    var miswakArchived = false;
    for (final habit in challengeHabitsFor(group)) {
      if (keep.contains(habit)) continue;
      for (final key in challengeHabitKeys(habit)) {
        final item = cards[key] ?? extras[key];
        if (item == null) continue;
        switch (challengeDropAction(item, challenge)) {
          case ChallengeDropArchive():
            await _tracker.archiveTrackerItem(item.id);
            if (habit == ChallengeHabit.miswak) miswakArchived = true;
          case ChallengeDropRestore(
            :final targetValue,
            :final sessionTarget,
            :final routineSlot,
            :final metadataJson,
          ):
            await _tracker.restoreItemTargetsAndTimes(
              trackerItemId: item.id,
              targetValue: targetValue,
              sessionTarget: sessionTarget,
              routineSlot: routineSlot,
              metadataJson: metadataJson,
            );
          case ChallengeDropLeave():
            break;
        }
      }
    }
    if (miswakArchived &&
        await _settings.getSettingValue(
              challengeMiswakSetAsideSettingKey(challenge),
            ) !=
            null) {
      await _amalSet.apply(challengeExtraAmalItems(l10n), pageItemsOnly: true);
    }
  }

  /// The end screen closed without an answer: it does not open by itself
  /// again (the Home card still offers it).
  Future<void> putHabitsOff(AmalChallenge challenge) async {
    if (await _settings.getSettingValue(challengeHabitsSettingKey(challenge)) !=
        null) {
      return;
    }
    await _settings.setSettingValue(
      challengeHabitsSettingKey(challenge),
      challengeHabitsLater,
    );
  }
}
