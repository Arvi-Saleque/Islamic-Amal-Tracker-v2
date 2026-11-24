import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/localization/background_l10n_loader.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/localization/locale_controller.dart';
import '../../focus/presentation/focus_timer_controller.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../mentor/presentation/mentor_unlock.dart';
import '../../routine_times/routine_times_providers.dart';
import '../../screen_time/presentation/screen_time_providers.dart';
import '../../settings/data/settings_repository.dart';
import '../domain/focus_lock.dart';
import '../domain/salah_lock.dart';
import 'salah_lock_providers.dart';

final focusLockSettingsProvider = StreamProvider<FocusLockSettings>((ref) {
  return ref
      .watch(settingsRepositoryProvider)
      .watchSettingValue(focusLockSettingKey)
      .map(FocusLockSettings.decode);
});

final focusLockSettingsNowProvider = Provider<FocusLockSettings>((ref) {
  return ref.watch(focusLockSettingsProvider).value ??
      const FocusLockSettings();
});

Future<void> saveFocusLockSettings(WidgetRef ref, FocusLockSettings settings) =>
    ref
        .read(settingsRepositoryProvider)
        .setSettingValue(focusLockSettingKey, settings.encode());

/// The user's additions to and removals from the focus lock (this phone
/// only).
final focusLockAppsProvider = NotifierProvider<LockApps, LockAppChoice>(
  () => LockApps('focus'),
);

/// The packages the focus lock covers.
final focusLockBlockedProvider = FutureProvider<Set<String>>((ref) async {
  final apps = await ref.watch(launchableAppsProvider.future);
  final choice = ref.watch(focusLockAppsProvider);
  return salahLockBlocked(
    apps: apps,
    kinds: ref.watch(appKindOverridesProvider),
    added: choice.added,
    removed: choice.removed,
  );
});

/// Every routine time on the coming [salahLockDays] days, resolved to
/// instants (for the picked ones' windows and the settings page).
final focusLockTimeSpansProvider = FutureProvider<List<FocusLockTimeSpan>>((
  ref,
) async {
  final today = ref.watch(todayDateProvider);
  ref.watch(localeControllerProvider);
  final l10n = await loadBackgroundL10n(ref.read(appDatabaseProvider));
  final spans = <FocusLockTimeSpan>[];
  for (var i = 0; i < salahLockDays; i++) {
    final day = DateTime(today.year, today.month, today.day + i);
    final view = await ref.watch(routineDayViewProvider(day).future);
    DateTime at(int minute) => day.add(Duration(minutes: minute));
    for (final block in view.plan.blocks) {
      if (block.carriedOver) continue;
      final time = view.timeOf(block);
      if (time == null) continue;
      spans.add(
        FocusLockTimeSpan(
          key: time.key.value,
          title: routineTimeName(l10n, time),
          day: day,
          start: at(block.span.start),
          end: at(block.span.end),
        ),
      );
    }
  }
  return spans;
});

String _timerTitle(AppLocalizations l10n, String? label) =>
    (label == null || label.trim().isEmpty)
    ? l10n.focusLockDefaultTitle
    : label.trim();

/// The focus lock windows from now on.
final focusLockWindowsProvider = FutureProvider<List<FocusLockWindow>>((
  ref,
) async {
  final settings = await ref.watch(focusLockSettingsProvider.future);
  if (!settings.on) return const [];
  final now = DateTime.now();
  final windows = <FocusLockWindow>[];
  if (settings.timer) {
    final state = ref.watch(focusTimerProvider);
    if (state != null) {
      ref.watch(localeControllerProvider);
      final l10n = await loadBackgroundL10n(ref.read(appDatabaseProvider));
      windows.addAll(
        focusTimerWindows(
          state,
          now: now,
          title: _timerTitle(l10n, state.link.label),
        ),
      );
    }
  }
  if (settings.times.isNotEmpty) {
    final spans = await ref.watch(focusLockTimeSpansProvider.future);
    windows.addAll(
      focusTimeWindows(settings: settings, spans: spans, now: now),
    );
  }
  windows.sort((a, b) => a.start.compareTo(b.start));
  return windows;
});

/// The plan sent to the phone.
final focusLockConfigProvider = FutureProvider<String>((ref) async {
  final windows = await ref.watch(focusLockWindowsProvider.future);
  if (windows.isEmpty) {
    return jsonEncode({'kind': 'focus', 'windows': const []});
  }
  final settings = ref.watch(focusLockSettingsNowProvider);
  final blocked = await ref.watch(focusLockBlockedProvider.future);
  ref.watch(localeControllerProvider);
  final l10n = await loadBackgroundL10n(ref.read(appDatabaseProvider));
  final rule = StrictUnlockRule.of(
    settings.difficulty.effective(
      hasMentorCode: ref.watch(hardModeAvailableProvider),
    ),
  );
  return jsonEncode({
    'kind': 'focus',
    'dnd': settings.dnd,
    'windows': [for (final w in windows) w.toJson()],
    'blocked': blocked.toList()..sort(),
    'sentence': rule.needsSentence ? l10n.focusLockSentence : '',
    'waitSeconds': rule.waitSeconds,
    'unlockMinutes': rule.unlockMinutes,
    'maxUnlocksPerDay': rule.maxPerDay,
    'hard': rule.mentorCode,
    'labels': {
      'title': l10n.focusLockScreenTitle('{title}'),
      'until': l10n.salahLockScreenUntil('{time}'),
      // Digits and times on the native screen follow the app's language.
      'localeCode': l10n.localeName,
      'prayed': '',
      'unlockAnyway': l10n.salahLockOpenAnyway,
      'goBack': l10n.salahLockGoBack,
      'typeSentence': rule.needsSentence
          ? l10n.salahLockTypeSentence
          : l10n.focusLockSoftQuestion,
      'wait': l10n.salahLockWait('{seconds}'),
      'unlocksLeft': l10n.salahLockUnlocksLeft('{count}'),
      'noUnlocksLeft': l10n.salahLockNoUnlocksLeft,
      'enterCode': l10n.hardEnterCode,
      'wrongCode': l10n.hardWrongCode,
      'noCode': l10n.hardNoCode,
      'notificationTitle': l10n.focusLockTitle,
      'notificationBody': l10n.focusLockNotificationBody('{title}', '{time}'),
      'channelName': l10n.strictLockChannel,
    },
  });
});

/// Keeps the phone's focus plan equal to the settings and the timer (app
/// root, after onboarding).
final focusLockSyncProvider = Provider<void>((ref) {
  String? last;
  ref.listen(focusLockConfigProvider, (_, next) {
    if (next.hasError) {
      debugPrint('Focus lock plan failed: ${next.error}');
    }
    final config = next.value;
    if (config == null || next.isLoading || config == last) return;
    last = config;
    debugPrint('Focus lock plan sent (${config.length} chars)');
    unawaited(
      ref
          .read(salahLockApiProvider)
          .setConfig(config, kind: 'focus')
          .catchError((Object e) {
            debugPrint('Focus lock sync failed: $e');
          }),
    );
  }, fireImmediately: true);
});
