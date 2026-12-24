import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/database/default_tracker_category_identity.dart';
import '../../../core/localization/background_l10n_loader.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../../prayer/data/prayer_time_service.dart';
import '../../prayer/data/prayer_time_zone.dart';
import '../../settings/data/settings_repository.dart';
import '../../tracker/data/tracker_repository.dart';
import '../../tracker/presentation/dhikr/utils/dhikr_l10n_helper.dart';
import '../../smart/data/smart_event_types.dart';
import 'dhikr_interval_ios.dart';
import 'dhikr_interval_ios_notifications.dart';
import 'dhikr_interval_settings.dart';
import 'dhikr_interval_target.dart';
import 'notification_budget.dart';

final dhikrIntervalServiceProvider = Provider<DhikrIntervalService>((ref) {
  return DhikrIntervalService(
    settingsRepository: ref.watch(settingsRepositoryProvider),
    trackerRepository: ref.watch(trackerRepositoryProvider),
    loadL10n: () => loadBackgroundL10n(ref.read(appDatabaseProvider)),
    scheduleOnIos: limitsPendingNotifications
        ? (settings, l10n) => scheduleDhikrOnIos(ref, settings, l10n)
        : null,
    anchorsFor: (date) => dhikrDayAnchorsFor(ref, date),
  );
});

/// The day's prayer times for the reminder plan (Fajr at 5:00 and no
/// prayer guard without a location), like the native planner's anchors.
Future<DhikrDayAnchors> dhikrDayAnchorsFor(Ref ref, DateTime date) async {
  final day = DateTime(date.year, date.month, date.day);
  try {
    final times = (await ref.read(prayerTimesProvider(day).future))?.times;
    if (times == null) return DhikrDayAnchors.fallback(day);
    DateTime at(TimeOfDay time) => DateTime.fromMillisecondsSinceEpoch(
      prayerWallClockDateTime(
        date: day,
        time: time,
        timezone: times.timezone,
      ).millisecondsSinceEpoch,
    );
    return DhikrDayAnchors(
      fajr: at(times.fajr),
      prayerStarts: [
        at(times.dhuhr),
        at(times.asr),
        at(times.maghrib),
        at(times.isha),
      ],
    );
  } catch (_) {
    return DhikrDayAnchors.fallback(day);
  }
}

/// Durood/Istighfar interval reminders: stores the settings (synced
/// app_settings), links them to a dhikr tracker item and hands them to the
/// native scheduler (`DhikrIntervalScheduler.kt`), which does the rest.
class DhikrIntervalService {
  DhikrIntervalService({
    required SettingsRepository settingsRepository,
    required TrackerRepository trackerRepository,
    required Future<AppLocalizations> Function() loadL10n,
    MethodChannel channel = const MethodChannel('iam/native_alarm'),
    bool? isAndroid,
    this.scheduleOnIos,
    Future<DhikrDayAnchors> Function(DateTime date)? anchorsFor,
  }) : _anchorsFor = anchorsFor,
       _settings = settingsRepository,
       _tracker = trackerRepository,
       _loadL10n = loadL10n,
       _channel = channel,
       _isAndroid = isAndroid ?? (!kIsWeb && Platform.isAndroid);

  final SettingsRepository _settings;
  final TrackerRepository _tracker;
  final Future<AppLocalizations> Function() _loadL10n;
  final MethodChannel _channel;
  final bool _isAndroid;

  /// The day's prayer times for the reminder plan; Fajr at 5:00 without.
  final Future<DhikrDayAnchors> Function(DateTime date)? _anchorsFor;

  Future<DhikrDayAnchors> _anchors(DateTime date) async {
    final read = _anchorsFor;
    if (read == null) return DhikrDayAnchors.fallback(date);
    try {
      return await read(date);
    } catch (_) {
      return DhikrDayAnchors.fallback(date);
    }
  }

  /// Plans the reminders as iOS notifications (`dhikr_interval_ios.dart`);
  /// null off iOS.
  final Future<bool> Function(
    List<DhikrIntervalSettings> settings,
    AppLocalizations l10n,
  )?
  scheduleOnIos;

  Stream<DhikrIntervalSettings> watch(DhikrIntervalKind kind) => _settings
      .watchSettingValue(kind.settingKey)
      .distinct()
      .map((raw) => DhikrIntervalSettings.decode(kind, raw));

  /// Changes when dhikr items are added, archived, pulled or restored, so
  /// the native "Recited" target can be resolved again.
  Stream<String> watchTrackerItemsSignature() => _tracker
      .watchItems(TrackerSection.dhikr)
      .map((items) => [for (final item in items) item.id].join(','))
      .distinct();

  Future<DhikrIntervalSettings> read(DhikrIntervalKind kind) async =>
      DhikrIntervalSettings.decode(
        kind,
        await _settings.getSettingValue(kind.settingKey),
      );

  /// Saves [settings] and re-arms the native reminders. Turning a kind on
  /// first makes sure a dhikr tracker item exists for "Recited".
  ///
  /// The setting is synced, so it stores the item's remote id: local ids
  /// differ per phone (an item pulled or restored from the cloud gets
  /// id = remote id). [pushToNative] turns it back into this phone's id.
  Future<DhikrIntervalSettings> save(DhikrIntervalSettings settings) async {
    var next = settings;
    // Changed on a day: the reminders already gone keep their count in
    // today's target, the rest follow the new settings.
    final before = await read(next.kind);
    if (before.plansDifferently(next)) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      next = next.copyWith(
        dayLedger: dhikrIntervalLedgerAt(
          before: before,
          previous: before.dayLedger,
          date: today,
          now: now,
          anchors: await _anchors(today),
          activeSince: await _activeSince(before),
        ),
      );
    }
    if (next.enabled) {
      final item = await ensureTrackerItem(next.kind, next.trackerItemId);
      if (item != null) next = next.copyWith(trackerItemId: item.remoteId);
    }
    await _settings.setSettingValue(next.kind.settingKey, next.encode());
    // The user changed this kind, so they want it today: drop its
    // "Not today".
    await pushToNative(resumeKinds: [next.kind]);
    return next;
  }

  /// The dhikr tracker item "Recited" adds to: [preferredId] (a remote or a
  /// local id) when that item is still active, else an existing
  /// Durood/Istighfar item, else a new one.
  Future<TrackerItem?> ensureTrackerItem(
    DhikrIntervalKind kind,
    String? preferredId,
  ) async {
    try {
      final existing = await findTrackerItem(kind, preferredId);
      if (existing != null) return existing;

      final categoryId = defaultTrackerCategoryId(
        section: TrackerSection.dhikr,
        canonicalName: _categoryName(kind),
      );
      final l10n = await _loadL10n();
      final createdId = await _tracker.createTrackerItem(
        section: TrackerSection.dhikr,
        categoryId: await _ensureCategory(kind, categoryId),
        title: kind == DhikrIntervalKind.durood
            ? l10n.onboardingItemDurood
            : l10n.onboardingItemAstaghfirullah,
        trackerType: TrackerType.counter,
        targetValue: 100,
        unit: 'count',
        iconKey: 'repeat',
        colorToken: 'dhikr',
        metadataJson: jsonEncode({
          'source': 'dhikr_interval',
          'key': 'dhikr_interval_${kind.id}',
        }),
      );
      final items = await _tracker.getItems(TrackerSection.dhikr);
      return items.where((item) => item.id == createdId).firstOrNull;
    } catch (error) {
      debugPrint('Dhikr reminder tracker item failed for ${kind.id}: $error');
      return null;
    }
  }

  /// An active dhikr item for [kind] without creating one: the item
  /// [preferredId] names (remote or local id), else the app's own
  /// Durood/Istighfar item ([isDhikrIntervalItem]). No guess by category
  /// (2026-11-24): a user's own dhikr in the Durood category, like
  /// "দরুদে ইবরাহিম", got the reminder's counts. The user's card (the
  /// preset's, the challenge's) comes before one the reminder made, also
  /// when [preferredId] names the reminder's (2026-12-07: two cards).
  Future<TrackerItem?> findTrackerItem(
    DhikrIntervalKind kind,
    String? preferredId,
  ) async {
    final items = await _tracker.getItems(TrackerSection.dhikr);
    final matches = dhikrIntervalItemsOf(kind, items);
    // The amal challenge's card ([dhikrIntervalItemsOf] puts it first) is
    // the one: its target follows the reminders too (the owner,
    // 2026-12-11), whatever card the settings point at.
    final first = matches.firstOrNull;
    if (first != null && _challengeDhikrKeyOf(first) != null) return first;
    if (preferredId != null && preferredId.isNotEmpty) {
      for (final item in items) {
        if (item.remoteId == preferredId || item.id == preferredId) {
          if (_isReminderMade(item) && matches.isNotEmpty) {
            return matches.first;
          }
          return item;
        }
      }
    }
    return matches.firstOrNull;
  }

  /// One card per kind: a Durood/Istighfar card the reminder made beside
  /// the user's own (the preset's, the challenge's) goes into it, counts
  /// of every day too, and is hidden, not deleted (2026-12-07). Runs before
  /// every push (start, resume, a dhikr added).
  Future<void> mergeDuplicateItems() async {
    try {
      await _tracker.hideArchivedMergedDhikrItems();
    } catch (error) {
      debugPrint('Dhikr reminder merge cleanup failed: $error');
    }
    for (final kind in DhikrIntervalKind.values) {
      try {
        final items = await _tracker.getItems(TrackerSection.dhikr);
        final all = dhikrIntervalItemsOf(kind, items);
        if (all.length < 2) continue;
        final into = all.first;
        if (_isReminderMade(into)) continue;
        for (final extra in all.skip(1).where(_isReminderMade)) {
          await _tracker.mergeDhikrItemInto(
            fromItemId: extra.id,
            intoItemId: into.id,
          );
        }
        final settings = await read(kind);
        final id = settings.trackerItemId;
        if (id != null && id != into.remoteId && id != into.id) {
          await _settings.setSettingValue(
            kind.settingKey,
            settings.copyWith(trackerItemId: into.remoteId).encode(),
          );
        }
      } catch (error) {
        debugPrint('Dhikr reminder merge for ${kind.id} failed: $error');
      }
    }
  }

  Future<String> _ensureCategory(
    DhikrIntervalKind kind,
    String defaultCategoryId,
  ) async {
    final categories = await _tracker.getCategories(TrackerSection.dhikr);
    for (final category in categories) {
      if (category.id == defaultCategoryId) return category.id;
    }
    final name = _categoryName(kind).toLowerCase();
    for (final category in categories) {
      if (category.name.trim().toLowerCase() == name) return category.id;
    }
    return _tracker.createCategory(
      section: TrackerSection.dhikr,
      name: _categoryName(kind),
      iconKey: 'repeat',
      colorToken: 'dhikr',
    );
  }

  /// Sends both kinds' settings and the notification texts to native code,
  /// which arms the next reminder. [resumeKinds] also drops their
  /// "Not today" (only for a change the user made in Settings).
  Future<bool> pushToNative({
    List<DhikrIntervalKind> resumeKinds = const [],
  }) async {
    await mergeDuplicateItems();
    if (!_isAndroid) return _pushToIos();
    try {
      final l10n = await _loadL10n();
      final settings = [
        for (final kind in DhikrIntervalKind.values)
          await _withLocalTrackerItemId(await read(kind)),
      ];
      final config = buildDhikrIntervalNativeConfig(
        settings,
        dhikrIntervalNativeLabels(l10n, settings),
      );
      final result = await _channel.invokeMethod<bool>(
        'setDhikrIntervalConfig',
        {
          'config': config,
          if (resumeKinds.isNotEmpty)
            'resumeKinds': [for (final kind in resumeKinds) kind.id],
        },
      );
      await refreshReminderTargets();
      return result == true;
    } catch (error) {
      debugPrint('Dhikr reminder native update failed: $error');
      return false;
    }
  }

  /// iOS: adds the "Recited" taps made on notifications to the tracker,
  /// then plans the day's reminders again.
  Future<bool> _pushToIos() async {
    final schedule = scheduleOnIos;
    if (schedule == null) return false;
    try {
      await applyIosPendingTaps();
      final settings = [
        for (final kind in DhikrIntervalKind.values) await read(kind),
      ];
      final scheduled = await schedule(settings, await _loadL10n());
      await refreshReminderTargets();
      return scheduled;
    } catch (error) {
      debugPrint('Dhikr reminder iOS update failed: $error');
      return false;
    }
  }

  /// Adds every stored "Recited" tap to its Durood/Istighfar item (made if
  /// there is none yet). A tap that cannot be added (the day is no longer
  /// editable, no item) is dropped, not retried.
  Future<void> applyIosPendingTaps() async {
    final taps = await takeDhikrIosPendingTaps();
    for (final tap in taps) {
      try {
        final settings = await read(tap.kind);
        final item = await ensureTrackerItem(tap.kind, settings.trackerItemId);
        if (item == null) continue;
        await _tracker.addDhikrCount(
          trackerItemId: item.id,
          date: DateTime(tap.at.year, tap.at.month, tap.at.day),
          amount: tap.amount,
          source: SmartEventSource.reminder,
          actionAt: tap.at,
          fromReminder: true,
        );
      } catch (error) {
        debugPrint('Dhikr reminder tap was not added: $error');
      }
    }
  }

  /// [settings] with this phone's local id of the "Recited" item, which is
  /// what native events must carry. If that item was archived, another
  /// Durood/Istighfar item is used. With none (e.g. the default-on reminder
  /// of a user who never had such an item), native gets a placeholder and the
  /// item is made when "Recited" is first applied
  /// (`resolvePendingTrackerItemId`), not at startup: nothing is written
  /// before a restore or the first pull could bring the user's own item.
  Future<DhikrIntervalSettings> _withLocalTrackerItemId(
    DhikrIntervalSettings settings,
  ) async {
    if (!settings.enabled) return settings;
    TrackerItem? item;
    try {
      item = await findTrackerItem(settings.kind, settings.trackerItemId);
    } catch (_) {
      item = null;
    }
    // copyWith keeps every other setting, the own message too (it was
    // dropped here before 2026-11-19, so native never got it).
    return settings.copyWith(
      trackerItemId: item?.id ?? dhikrIntervalPendingItemId(settings.kind),
    );
  }

  /// The local item id for a "Recited" event that carried a placeholder
  /// ([dhikrIntervalPendingItemId]): an existing Durood/Istighfar item, or a
  /// new one. Null if [id] is not a placeholder.
  Future<String?> resolvePendingTrackerItemId(String id) async {
    final kind = dhikrIntervalKindForPendingItemId(id);
    if (kind == null) return null;
    final item = await ensureTrackerItem(kind, null);
    return item?.id;
  }

  /// Sets each Durood/Istighfar dhikr's day target to what its reminders
  /// plan today: the reminders × the count per tap (a change made today
  /// keeps the earlier reminders' count, "Not today" keeps only those that
  /// rang), plus the dhikr's routine times; a larger target the user typed
  /// stays. Runs with every push (settings, resume, a new day).
  Future<void> refreshReminderTargets() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final pausedAt = (await status()).pausedAt;
    for (final kind in DhikrIntervalKind.values) {
      try {
        final settings = await read(kind);
        final item = await findTrackerItem(kind, settings.trackerItemId);
        if (item == null) continue;
        final activeSince = await _activeSince(settings);
        final target = settings.enabled
            ? dhikrIntervalDayTarget(
                settings,
                today,
                await _anchors(today),
                ledger: settings.dayLedger,
                pausedAt: pausedAt[kind],
                activeSince: activeSince,
              )
            : 0;
        await _tracker.applyDhikrReminderTarget(item.id, target);
      } catch (error) {
        debugPrint('Dhikr reminder target for ${kind.id} failed: $error');
      }
    }
  }

  /// Since when this phone rings [settings]'s kind: first seen on (a new
  /// install, the default-on reminder) or turned on. Kept on the phone only
  /// (not synced: another phone's reminders say nothing about this one's),
  /// and dropped while the kind is off. Null when it cannot be read (tests).
  Future<DateTime?> _activeSince(DhikrIntervalSettings settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$dhikrIntervalActiveSincePrefix${settings.kind.id}';
      if (!settings.enabled) {
        await prefs.remove(key);
        return null;
      }
      final stored = prefs.getInt(key);
      if (stored != null && stored > 0) {
        return DateTime.fromMillisecondsSinceEpoch(stored);
      }
      final now = DateTime.now();
      await prefs.setInt(key, now.millisecondsSinceEpoch);
      return now;
    } catch (_) {
      return null;
    }
  }

  /// Today's plan of [kind] for Settings: the reminders of a whole day,
  /// the count per tap, and today's target (lower after "Not today" or a
  /// change made today).
  Future<DhikrIntervalTodayPlan> todayPlan(DhikrIntervalKind kind) async {
    final settings = await read(kind);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final anchors = await _anchors(today);
    final full = dhikrIntervalOccurrences(settings, today, anchors).length;
    final activeSince = await _activeSince(settings);
    final target = settings.enabled
        ? dhikrIntervalDayTarget(
            settings,
            today,
            anchors,
            ledger: settings.dayLedger,
            pausedAt: (await status()).pausedAt[kind],
            activeSince: activeSince,
          )
        : 0;
    return (reminders: full, count: settings.countPerTap, target: target);
  }

  /// The next reminder and the kinds a "Not today" silences right now.
  Future<DhikrIntervalStatus> status() async {
    if (!_isAndroid) return const DhikrIntervalStatus();
    try {
      return DhikrIntervalStatus.fromNative(
        await _channel.invokeMethod<Object?>('getDhikrIntervalStatus'),
      );
    } catch (_) {
      return const DhikrIntervalStatus();
    }
  }

  /// "Turn on again today": drops "Not today" for both kinds.
  Future<bool> resumeToday() async {
    if (!_isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('resumeDhikrIntervalToday') ==
          true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> preview(DhikrIntervalKind kind) async {
    if (!_isAndroid) return false;
    try {
      await pushToNative();
      final shown = await _channel.invokeMethod<bool>(
        'previewDhikrIntervalReminder',
        {'kind': kind.id},
      );
      return shown == true;
    } catch (_) {
      return false;
    }
  }

  /// Both kinds together, once, after [delay] (for screenshots: lock the
  /// phone to see the full screen).
  Future<bool> previewTogether({
    Duration delay = const Duration(minutes: 1),
  }) async {
    if (!_isAndroid) return false;
    try {
      await pushToNative();
      final scheduled = await _channel.invokeMethod<bool>(
        'scheduleDhikrIntervalPreview',
        {'delayMillis': delay.inMilliseconds},
      );
      return scheduled == true;
    } catch (_) {
      return false;
    }
  }

  static String _categoryName(DhikrIntervalKind kind) =>
      kind == DhikrIntervalKind.durood ? 'Durood' : 'Istighfar';

  static bool _isReminderMade(TrackerItem item) =>
      (_metadataKey(item) ?? '').startsWith('dhikr_interval_');

  static String? _metadataKey(TrackerItem item) => dhikrItemMetadataKey(item);
}

/// What native code reports about the Durood/Istighfar schedule.
class DhikrIntervalStatus {
  const DhikrIntervalStatus({
    this.nextFire,
    this.paused = const {},
    this.pausedAt = const {},
  });

  factory DhikrIntervalStatus.fromNative(Object? raw) {
    if (raw is! Map) return const DhikrIntervalStatus();
    final millis = raw['nextFire'];
    final paused = raw['paused'];
    final pausedAt = raw['pausedAt'];
    return DhikrIntervalStatus(
      pausedAt: {
        if (pausedAt is Map)
          for (final kind in DhikrIntervalKind.values)
            if (pausedAt[kind.id] is int)
              kind: DateTime.fromMillisecondsSinceEpoch(
                pausedAt[kind.id] as int,
              ),
      },
      nextFire: millis is int
          ? DateTime.fromMillisecondsSinceEpoch(millis)
          : null,
      paused: {
        if (paused is List)
          for (final kind in DhikrIntervalKind.values)
            if (paused.contains(kind.id)) kind,
      },
    );
  }

  /// When the next reminder of either kind rings; null when none is armed.
  final DateTime? nextFire;

  /// Turned-on kinds that "Not today" silences until the end of today's
  /// reminder window.
  final Set<DhikrIntervalKind> paused;

  /// When "Not today" was pressed, for the kinds in [paused].
  final Map<DhikrIntervalKind, DateTime> pausedAt;
}

/// SharedPreferences key prefix of [DhikrIntervalService._activeSince].
const dhikrIntervalActiveSincePrefix = 'dhikr_interval.active_since.';

/// Native notification texts; counts use the user's digits.
DhikrIntervalNativeLabels dhikrIntervalNativeLabels(
  AppLocalizations l10n,
  List<DhikrIntervalSettings> settings,
) {
  DhikrIntervalSettings of(DhikrIntervalKind kind) => settings.firstWhere(
    (s) => s.kind == kind,
    orElse: () => DhikrIntervalSettings(kind: kind),
  );
  String countOf(DhikrIntervalKind kind) => AppTimeFormatter.localizeDigits(
    '${of(kind).countPerTap}',
    l10n.localeName,
  );

  final durood = countOf(DhikrIntervalKind.durood);
  final istighfar = countOf(DhikrIntervalKind.istighfar);
  // The user's own text wins; when both are due together and either has
  // its own text, both texts are shown, one per line.
  final duroodMessage = of(DhikrIntervalKind.durood).message;
  final istighfarMessage = of(DhikrIntervalKind.istighfar).message;
  final duroodBody = duroodMessage ?? l10n.dhikrIntervalNotifDuroodBody;
  final istighfarBody =
      istighfarMessage ?? l10n.dhikrIntervalNotifIstighfarBody;
  return DhikrIntervalNativeLabels(
    duroodTitle: l10n.dhikrIntervalNotifDuroodTitle,
    duroodBody: duroodBody,
    istighfarTitle: l10n.dhikrIntervalNotifIstighfarTitle,
    istighfarBody: istighfarBody,
    bothTitle: l10n.dhikrIntervalNotifBothTitle,
    bothBody: duroodMessage == null && istighfarMessage == null
        ? l10n.dhikrIntervalNotifBothBody
        : '$duroodBody\n$istighfarBody',
    duroodDone: l10n.dhikrIntervalNotifDuroodDone(durood),
    istighfarDone: l10n.dhikrIntervalNotifIstighfarDone(istighfar),
    notToday: l10n.dhikrIntervalNotifNotToday,
    duroodAdded: l10n.dhikrIntervalNotifDuroodAdded(durood),
    istighfarAdded: l10n.dhikrIntervalNotifIstighfarAdded(istighfar),
    channelSilent: l10n.dhikrIntervalChannelSilent,
    channelDurood: l10n.dhikrIntervalChannelDurood,
    channelIstighfar: l10n.dhikrIntervalChannelIstighfar,
    channelDescription: l10n.dhikrIntervalChannelDescription,
    close: l10n.dhikrIntervalNotifClose,
    duroodRecitedShort: l10n.dhikrIntervalNotifRecitedShort(durood),
    istighfarRecitedShort: l10n.dhikrIntervalNotifRecitedShort(istighfar),
    duroodShort: l10n.dhikrIntervalNotifDuroodShort,
    istighfarShort: l10n.dhikrIntervalNotifIstighfarShort,
    localeCode: l10n.localeName,
  );
}

/// A day of reminders: how many, the count each "Recited" adds, and what
/// today's target is.
typedef DhikrIntervalTodayPlan = ({int reminders, int count, int target});

/// `source` of the widget-queue event a reminder's "Recited" makes on
/// Android (`DhikrIntervalReceiver.done`).
const dhikrReminderEventSource = 'android_dhikr_reminder';

const _pendingItemIdPrefix = 'dhikr_interval:';

/// The "Recited" target sent to native when no Durood/Istighfar item exists
/// yet. Never stored; resolved by `DhikrIntervalService`.
String dhikrIntervalPendingItemId(DhikrIntervalKind kind) =>
    '$_pendingItemIdPrefix${kind.id}';

DhikrIntervalKind? dhikrIntervalKindForPendingItemId(String id) {
  if (!id.startsWith(_pendingItemIdPrefix)) return null;
  final kindId = id.substring(_pendingItemIdPrefix.length);
  for (final kind in DhikrIntervalKind.values) {
    if (kind.id == kindId) return kind;
  }
  return null;
}

/// The metadata keys of the app's own Durood/Istighfar items: the old
/// onboarding's and the reminder's.
Set<String> _dhikrIntervalItemKeys(DhikrIntervalKind kind) =>
    kind == DhikrIntervalKind.durood
    ? const {'dhikr_quran_durood_100', 'dhikr_interval_durood'}
    : const {'dhikr_quran_astaghfirullah_100', 'dhikr_interval_istighfar'};

/// The title keys ([DhikrL10nHelper.canonicalItemTitleKey]) of the app's
/// own Durood/Istighfar items, in both languages: the preset's and the
/// challenge's "দরুদ শরিফ"/"আস্তাগফিরুল্লাহ" and the reminder's "দরুদ".
Set<String> _dhikrIntervalTitleKeys(DhikrIntervalKind kind) =>
    kind == DhikrIntervalKind.durood
    ? const {'durood_shareef', 'durood', 'দরুদ', 'দরূদ'}
    : const {'astaghfirullah'};

/// The `key` in [item]'s metadata, if any.
String? dhikrItemMetadataKey(TrackerItem item) {
  final raw = item.metadataJson;
  if (raw == null || raw.trim().isEmpty) return null;
  try {
    final decoded = jsonDecode(raw);
    final key = decoded is Map ? decoded['key'] : null;
    return key is String ? key : null;
  } catch (_) {
    return null;
  }
}

/// Whether [item] is the app's own Durood/Istighfar (from a preset, the
/// challenge or the reminder; 2026-12-07): by its key or its exact title.
/// A dhikr the user named themselves ("দরুদে ইবরাহিম") is not.
bool isDhikrIntervalItem(DhikrIntervalKind kind, TrackerItem item) {
  final challengeKey = _challengeDhikrKeyOf(item);
  if (challengeKey != null) {
    return challengeKey ==
        (kind == DhikrIntervalKind.durood
            ? 'durood_shareef'
            : 'astaghfirullah');
  }
  final key = dhikrItemMetadataKey(item);
  if (key != null && _dhikrIntervalItemKeys(kind).contains(key)) return true;
  final title = DhikrL10nHelper.canonicalItemTitleKey(item.title);
  return _dhikrIntervalTitleKeys(kind).contains(title);
}

/// Which reminder [item] is the app's own card of, if any.
DhikrIntervalKind? dhikrIntervalKindOf(TrackerItem item) {
  for (final kind in DhikrIntervalKind.values) {
    if (isDhikrIntervalItem(kind, item)) return kind;
  }
  return null;
}

/// [items] that are [kind]'s own card: the amal challenge's card first
/// (its tag, even after a rename; the owner, 2026-12-11: reminders count
/// into the challenge's card), then the user's (not one the reminder
/// made), then the oldest.
List<TrackerItem> dhikrIntervalItemsOf(
  DhikrIntervalKind kind,
  List<TrackerItem> items,
) {
  bool reminderMade(TrackerItem item) =>
      (dhikrItemMetadataKey(item) ?? '').startsWith('dhikr_interval_');
  final challengeKey = kind == DhikrIntervalKind.durood
      ? 'durood_shareef'
      : 'astaghfirullah';
  bool challengeCard(TrackerItem item) =>
      _challengeDhikrKeyOf(item) == challengeKey;
  return [
    for (final item in items)
      if (isDhikrIntervalItem(kind, item) || challengeCard(item)) item,
  ]..sort((a, b) {
    final challenge = (challengeCard(b) ? 1 : 0) - (challengeCard(a) ? 1 : 0);
    if (challenge != 0) return challenge;
    final made = (reminderMade(a) ? 1 : 0) - (reminderMade(b) ? 1 : 0);
    if (made != 0) return made;
    return a.createdAt.compareTo(b.createdAt);
  });
}

/// The amal challenge dhikr key in [item]'s metadata (`challenge_key`, see
/// `features/challenge/data/challenge_cards.dart`), if any.
String? _challengeDhikrKeyOf(TrackerItem item) {
  final raw = item.metadataJson;
  if (raw == null || raw.trim().isEmpty) return null;
  try {
    final decoded = jsonDecode(raw);
    final key = decoded is Map ? decoded['challenge_key'] : null;
    return key is String ? key : null;
  } catch (_) {
    return null;
  }
}
