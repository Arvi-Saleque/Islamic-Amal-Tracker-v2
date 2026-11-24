import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/background_l10n_loader.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/localization/locale_controller.dart';
import '../../day_planner/presentation/providers/day_planner_providers.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../mentor/presentation/mentor_unlock.dart';
import '../../prayer/data/jamaah_settings_repository.dart';
import '../../prayer/data/prayer_repository.dart';
import '../../screen_time/presentation/screen_time_providers.dart';
import '../../settings/data/settings_repository.dart';
import '../data/salah_lock_api.dart';
import '../domain/focus_lock.dart';
import '../domain/salah_lock.dart';

final salahLockApiProvider = Provider<SalahLockApi>(
  (ref) => const MethodChannelSalahLockApi(),
);

final salahLockSettingsProvider = StreamProvider<SalahLockSettings>((ref) {
  return ref
      .watch(settingsRepositoryProvider)
      .watchSettingValue(salahLockSettingKey)
      .map(SalahLockSettings.decode);
});

final salahLockSettingsNowProvider = Provider<SalahLockSettings>((ref) {
  return ref.watch(salahLockSettingsProvider).value ??
      const SalahLockSettings();
});

Future<void> saveSalahLockSettings(WidgetRef ref, SalahLockSettings settings) =>
    ref
        .read(settingsRepositoryProvider)
        .setSettingValue(salahLockSettingKey, settings.encode());

/// "Display over other apps" (re-read when the app comes back).
final overlayPermissionProvider = FutureProvider<bool>((ref) {
  return ref.watch(salahLockApiProvider).canDrawOverlays();
});

/// Apps a launcher shows on this phone.
final launchableAppsProvider = FutureProvider((ref) {
  return ref.watch(salahLockApiProvider).launchableApps();
});

/// An app's launcher icon (PNG), kept once loaded so lists do not reload it.
final appIconProvider = FutureProvider.family<Uint8List?, String>((
  ref,
  packageName,
) {
  return ref.watch(salahLockApiProvider).appIcon(packageName);
});

typedef LockAppChoice = ({Set<String> added, Set<String> removed});

/// The user's additions to and removals from the salah lock (this phone
/// only).
final salahLockAppsProvider = NotifierProvider<LockApps, LockAppChoice>(
  () => LockApps('salah'),
);

/// A lock's app choice ([kind]: `salah` or `focus`).
class LockApps extends Notifier<LockAppChoice> {
  LockApps(this.kind);

  final String kind;

  @override
  LockAppChoice build() {
    readLockApps(kind).then((value) {
      if (value.added.isNotEmpty || value.removed.isNotEmpty) state = value;
    });
    return (added: <String>{}, removed: <String>{});
  }

  /// Turns [pkg] on or off in the lock; [byDefault] is whether it is locked
  /// without any choice (a time-wasting app).
  Future<void> set(
    String pkg, {
    required bool locked,
    required bool byDefault,
  }) {
    final added = {...state.added}..remove(pkg);
    final removed = {...state.removed}..remove(pkg);
    if (locked && !byDefault) added.add(pkg);
    if (!locked && byDefault) removed.add(pkg);
    state = (added: added, removed: removed);
    return writeLockApps(kind, added: added, removed: removed);
  }
}

/// The packages the salah lock covers.
final salahLockBlockedProvider = FutureProvider<Set<String>>((ref) async {
  final apps = await ref.watch(launchableAppsProvider.future);
  final choice = ref.watch(salahLockAppsProvider);
  return salahLockBlocked(
    apps: apps,
    kinds: ref.watch(appKindOverridesProvider),
    added: choice.added,
    removed: choice.removed,
  );
});

final _logsOfDayProvider = StreamProvider.family<List<PrayerLog>, DateTime>((
  ref,
  day,
) {
  return ref.watch(prayerRepositoryProvider).watchPrayerLogsForDate(day);
});

/// How many days ahead windows are planned (redone whenever the app runs).
const salahLockDays = 7;

bool _isMarked(PrayerLog log) =>
    log.fardStatus != FardStatus.notMarked.value ||
    (log.isJumuah && log.jumuahStatus != JumuahStatus.notMarked.value);

String salahLockPrayerName(AppLocalizations l10n, String prayer) =>
    switch (prayer) {
      'fajr' => l10n.prayerFajr,
      'dhuhr' => l10n.prayerDhuhr,
      'asr' => l10n.prayerAsr,
      'maghrib' => l10n.prayerMaghrib,
      _ => l10n.prayerIsha,
    };

/// Prayer start and jamaat instants of [days] (jamaat may be missing; on
/// Fridays Dhuhr uses the Jumu'ah jamaat when one is set).
Future<
  ({
    Map<DateTime, Map<String, DateTime>> starts,
    Map<DateTime, Map<String, DateTime>> jamaah,
  })
>
_prayerInstants(Ref ref, List<DateTime> days) async {
  JamaahSettings? jamaah;
  try {
    jamaah = await ref.watch(jamaahSettingsProvider.future);
  } catch (_) {}
  final starts = <DateTime, Map<String, DateTime>>{};
  final jamaahTimes = <DateTime, Map<String, DateTime>>{};
  for (final day in days) {
    final m = (await ref.watch(plannerPrayerDayProvider(day).future)).minutes;
    DateTime at(int minute) => day.add(Duration(minutes: minute));
    starts[day] = {
      'fajr': at(m.fajr),
      'dhuhr': at(m.dhuhr),
      'asr': at(m.asr),
      'maghrib': at(m.maghrib),
      'isha': at(m.isha),
    };
    final times = <String, DateTime>{};
    for (final p in salahLockPrayers) {
      final time =
          (p == 'dhuhr' && day.weekday == DateTime.friday
              ? jamaah?.getEffectiveTime(day, 'jumuah')
              : null) ??
          jamaah?.getEffectiveTime(day, p);
      if (time != null) {
        times[p] = day.add(Duration(hours: time.hour, minutes: time.minute));
      }
    }
    jamaahTimes[day] = times;
  }
  return (starts: starts, jamaah: jamaahTimes);
}

/// The windows of the coming days.
final salahLockWindowsProvider = FutureProvider<List<SalahLockWindow>>((
  ref,
) async {
  final settings = await ref.watch(salahLockSettingsProvider.future);
  if (!settings.on) return const [];
  final today = ref.watch(todayDateProvider);
  final days = [
    for (var i = 0; i < salahLockDays; i++)
      DateTime(today.year, today.month, today.day + i),
  ];
  final instants = await _prayerInstants(ref, days);
  final logs = await ref.watch(_logsOfDayProvider(today).future);
  final todayKey = SalahLockWindow(
    prayer: '',
    day: today,
    start: today,
    end: today,
  ).dayKey;
  final marked = {
    for (final log in logs)
      if (_isMarked(log)) '$todayKey|${log.prayerName}',
  };
  return salahLockWindows(
    settings: settings,
    days: days,
    starts: instants.starts,
    jamaah: instants.jamaah,
    marked: marked,
    now: DateTime.now(),
  );
});

/// Today's range of every prayer as the settings would make it (for the
/// settings page; ignores the master switch, marks and the clock).
final salahLockTodayRangesProvider =
    FutureProvider<Map<String, SalahLockWindow>>((ref) async {
      final settings = await ref.watch(salahLockSettingsProvider.future);
      final today = ref.watch(todayDateProvider);
      final instants = await _prayerInstants(ref, [today]);
      final everyPrayer = SalahLockSettings(
        on: true,
        rules: {
          for (final p in salahLockPrayers)
            p: settings.ruleOf(p).copyWith(on: true),
        },
      );
      return {
        for (final w in salahLockWindows(
          settings: everyPrayer,
          days: [today],
          starts: instants.starts,
          jamaah: instants.jamaah,
          marked: const {},
          now: today.subtract(const Duration(days: 1)),
        ))
          w.prayer: w,
      };
    });

/// Whether a jamaat time is set for [prayer] today (else the range falls
/// back to the prayer start).
final salahLockHasJamaahProvider = FutureProvider.family<bool, String>((
  ref,
  prayer,
) async {
  final today = ref.watch(todayDateProvider);
  final instants = await _prayerInstants(ref, [today]);
  return instants.jamaah[today]?[prayer] != null;
});

/// The plan sent to the phone.
final salahLockConfigProvider = FutureProvider<String>((ref) async {
  final windows = await ref.watch(salahLockWindowsProvider.future);
  if (windows.isEmpty) return jsonEncode({'windows': const []});
  final blocked = await ref.watch(salahLockBlockedProvider.future);
  final settings = ref.watch(salahLockSettingsNowProvider);
  final hard =
      settings.difficulty.effective(
        hasMentorCode: ref.watch(hardModeAvailableProvider),
      ) ==
      StrictDifficulty.hard;
  ref.watch(localeControllerProvider);
  final l10n = await loadBackgroundL10n(ref.read(appDatabaseProvider));
  return jsonEncode({
    'hard': hard,
    'kind': 'salah',
    'dnd': settings.dnd,
    'windows': [for (final w in windows) w.toJson()],
    'blocked': blocked.toList()..sort(),
    'sentence': hard ? '' : l10n.salahLockSentence,
    'waitSeconds': hard ? 0 : 30,
    'unlockMinutes': 10,
    'maxUnlocksPerDay': hard ? 20 : 3,
    'labels': {
      'title': l10n.salahLockScreenTitle('{prayer}'),
      'until': l10n.salahLockScreenUntil('{time}'),
      // Digits and times on the native screen follow the app's language.
      'localeCode': l10n.localeName,
      'prayed': l10n.salahLockPrayed,
      'unlockAnyway': l10n.salahLockOpenAnyway,
      'goBack': l10n.salahLockGoBack,
      'typeSentence': l10n.salahLockTypeSentence,
      'wait': l10n.salahLockWait('{seconds}'),
      'unlocksLeft': l10n.salahLockUnlocksLeft('{count}'),
      'noUnlocksLeft': l10n.salahLockNoUnlocksLeft,
      'enterCode': l10n.hardEnterCode,
      'wrongCode': l10n.hardWrongCode,
      'noCode': l10n.hardNoCode,
      'notificationTitle': l10n.salahLockTitle,
      'notificationBody': l10n.salahLockNotificationBody('{prayer}', '{time}'),
      'channelName': l10n.strictLockChannel,
      'prayerNames': {
        for (final p in salahLockPrayers) p: salahLockPrayerName(l10n, p),
      },
    },
  });
});

/// Keeps the phone's plan equal to the settings (app root, after
/// onboarding). Marking a prayer in the app changes the plan, which ends
/// that lock.
final salahLockSyncProvider = Provider<void>((ref) {
  String? last;
  ref.listen(salahLockConfigProvider, (_, next) {
    if (next.hasError) {
      debugPrint('Salah lock plan failed: ${next.error}');
    }
    final config = next.value;
    if (config == null || next.isLoading || config == last) return;
    last = config;
    debugPrint('Salah lock plan sent (${config.length} chars)');
    unawaited(
      ref.read(salahLockApiProvider).setConfig(config).catchError((Object e) {
        debugPrint('Salah lock sync failed: $e');
      }),
    );
  }, fireImmediately: true);
});
