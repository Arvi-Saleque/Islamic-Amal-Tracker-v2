import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/localization/background_l10n_loader.dart';
import '../../../core/localization/locale_controller.dart';
import '../../day_planner/presentation/providers/day_planner_providers.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../mentor/presentation/mentor_unlock.dart';
import '../../screen_time/presentation/screen_time_providers.dart';
import '../../settings/data/settings_repository.dart';
import '../domain/focus_lock.dart';
import '../domain/salah_lock.dart';
import '../domain/sleep_lock.dart';
import 'salah_lock_providers.dart';

final sleepLockSettingsProvider = StreamProvider<SleepLockSettings>((ref) {
  return ref
      .watch(settingsRepositoryProvider)
      .watchSettingValue(sleepLockSettingKey)
      .map(SleepLockSettings.decode);
});

final sleepLockSettingsNowProvider = Provider<SleepLockSettings>((ref) {
  return ref.watch(sleepLockSettingsProvider).value ??
      const SleepLockSettings();
});

Future<void> saveSleepLockSettings(WidgetRef ref, SleepLockSettings settings) =>
    ref
        .read(settingsRepositoryProvider)
        .setSettingValue(sleepLockSettingKey, settings.encode());

/// The user's additions to and removals from the sleep lock (this phone
/// only).
final sleepLockAppsProvider = NotifierProvider<LockApps, LockAppChoice>(
  () => LockApps('sleep'),
);

/// The packages the sleep lock covers.
final sleepLockBlockedProvider = FutureProvider<Set<String>>((ref) async {
  final apps = await ref.watch(launchableAppsProvider.future);
  final choice = ref.watch(sleepLockAppsProvider);
  return salahLockBlocked(
    apps: apps,
    kinds: ref.watch(appKindOverridesProvider),
    added: choice.added,
    removed: choice.removed,
  );
});

/// Fajr starts from yesterday to [salahLockDays] + 1 days ahead.
final _fajrStartsProvider = FutureProvider<Map<DateTime, DateTime>>((
  ref,
) async {
  final today = ref.watch(todayDateProvider);
  final fajr = <DateTime, DateTime>{};
  for (var i = -1; i <= salahLockDays + 1; i++) {
    final day = DateTime(today.year, today.month, today.day + i);
    final m = (await ref.watch(plannerPrayerDayProvider(day).future)).minutes;
    fajr[day] = day.add(Duration(minutes: m.fajr));
  }
  return fajr;
});

/// Every night's window as the settings would make it, ignoring the master
/// switch and the clock (for the settings page): last night, tonight, ….
final sleepLockPreviewProvider = FutureProvider<List<FocusLockWindow>>((
  ref,
) async {
  final settings = await ref.watch(sleepLockSettingsProvider.future);
  final today = ref.watch(todayDateProvider);
  final fajr = await ref.watch(_fajrStartsProvider.future);
  return [
    for (final i in const [-1, 0])
      ?sleepLockWindowOf(
        settings: settings,
        night: DateTime(today.year, today.month, today.day + i),
        fajr: fajr,
        title: '',
      ),
  ];
});

/// The sleep lock windows from now on (last night's when it still runs).
final sleepLockWindowsProvider = FutureProvider<List<FocusLockWindow>>((
  ref,
) async {
  final settings = await ref.watch(sleepLockSettingsProvider.future);
  if (!settings.on) return const [];
  final today = ref.watch(todayDateProvider);
  final fajr = await ref.watch(_fajrStartsProvider.future);
  ref.watch(localeControllerProvider);
  final l10n = await loadBackgroundL10n(ref.read(appDatabaseProvider));
  return sleepLockWindows(
    settings: settings,
    nights: [
      for (var i = -1; i < salahLockDays; i++)
        DateTime(today.year, today.month, today.day + i),
    ],
    fajr: fajr,
    now: DateTime.now(),
    title: l10n.sleepLockTitle,
  );
});

/// The plan sent to the phone.
final sleepLockConfigProvider = FutureProvider<String>((ref) async {
  final windows = await ref.watch(sleepLockWindowsProvider.future);
  if (windows.isEmpty) {
    return jsonEncode({'kind': 'sleep', 'windows': const []});
  }
  final settings = ref.watch(sleepLockSettingsNowProvider);
  final blocked = await ref.watch(sleepLockBlockedProvider.future);
  ref.watch(localeControllerProvider);
  final l10n = await loadBackgroundL10n(ref.read(appDatabaseProvider));
  final rule = StrictUnlockRule.of(
    settings.difficulty.effective(
      hasMentorCode: ref.watch(hardModeAvailableProvider),
    ),
  );
  return jsonEncode({
    'kind': 'sleep',
    'dnd': settings.dnd,
    'windows': [for (final w in windows) w.toJson()],
    'blocked': blocked.toList()..sort(),
    'sentence': rule.needsSentence ? l10n.sleepLockSentence : '',
    'waitSeconds': rule.waitSeconds,
    'unlockMinutes': rule.unlockMinutes,
    'maxUnlocksPerDay': rule.maxPerDay,
    'hard': rule.mentorCode,
    'labels': {
      'title': l10n.sleepLockScreenTitle,
      'until': l10n.salahLockScreenUntil('{time}'),
      // Digits and times on the native screen follow the app's language.
      'localeCode': l10n.localeName,
      'prayed': '',
      'unlockAnyway': l10n.salahLockOpenAnyway,
      'goBack': l10n.salahLockGoBack,
      'typeSentence': rule.needsSentence
          ? l10n.salahLockTypeSentence
          : l10n.sleepLockSoftQuestion,
      'wait': l10n.salahLockWait('{seconds}'),
      'unlocksLeft': l10n.salahLockUnlocksLeft('{count}'),
      'noUnlocksLeft': l10n.salahLockNoUnlocksLeft,
      'enterCode': l10n.hardEnterCode,
      'wrongCode': l10n.hardWrongCode,
      'noCode': l10n.hardNoCode,
      'notificationTitle': l10n.sleepLockTitle,
      'notificationBody': l10n.sleepLockNotificationBody('{time}'),
      'channelName': l10n.strictLockChannel,
    },
  });
});

/// Keeps the phone's sleep plan equal to the settings (app root, after
/// onboarding).
final sleepLockSyncProvider = Provider<void>((ref) {
  String? last;
  ref.listen(sleepLockConfigProvider, (_, next) {
    if (next.hasError) {
      debugPrint('Sleep lock plan failed: ${next.error}');
    }
    final config = next.value;
    if (config == null || next.isLoading || config == last) return;
    last = config;
    debugPrint('Sleep lock plan sent (${config.length} chars)');
    unawaited(
      ref
          .read(salahLockApiProvider)
          .setConfig(config, kind: 'sleep')
          .catchError((Object e) {
            debugPrint('Sleep lock sync failed: $e');
          }),
    );
  }, fireImmediately: true);
});
