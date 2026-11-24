import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/localization/background_l10n_loader.dart';
import '../../../core/localization/locale_controller.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../mentor/presentation/mentor_unlock.dart';
import '../../screen_time/domain/screen_time_rules.dart';
import '../../screen_time/presentation/screen_time_providers.dart';
import '../../settings/data/settings_repository.dart';
import '../domain/daily_limits.dart';
import '../domain/focus_lock.dart';
import 'salah_lock_providers.dart';

final dailyLimitSettingsProvider = StreamProvider<DailyLimitSettings>((ref) {
  return ref
      .watch(settingsRepositoryProvider)
      .watchSettingValue(dailyLimitSettingKey)
      .map(DailyLimitSettings.decode);
});

final dailyLimitSettingsNowProvider = Provider<DailyLimitSettings>((ref) {
  return ref.watch(dailyLimitSettingsProvider).value ??
      const DailyLimitSettings();
});

Future<void> saveDailyLimitSettings(
  WidgetRef ref,
  DailyLimitSettings settings,
) => ref
    .read(settingsRepositoryProvider)
    .setSettingValue(dailyLimitSettingKey, settings.encode());

/// The time-wasting apps on this phone (they share the total limit).
final dailyLimitWasteAppsProvider = FutureProvider<Set<String>>((ref) async {
  final apps = await ref.watch(launchableAppsProvider.future);
  final kinds = ref.watch(appKindOverridesProvider);
  return {
    for (final app in apps)
      if (kindOf(app, kinds) == AppKind.waste) app.packageName,
  };
});

/// Today's use per package and of the time-wasting apps (null without
/// usage access).
final dailyLimitUsageProvider =
    FutureProvider<({Map<String, int> apps, int wasteMs})?>((ref) async {
      final today = ref.watch(todayDateProvider);
      final summary = await ref.watch(screenTimeSummaryProvider(today).future);
      if (summary == null) return null;
      return (
        apps: {for (final a in summary.topApps) a.packageName: a.ms},
        wasteMs: summary.wasteMs,
      );
    });

/// The limits sent to the phone ("{}" when off or nothing is set).
final dailyLimitConfigProvider = FutureProvider<String>((ref) async {
  final settings = await ref.watch(dailyLimitSettingsProvider.future);
  if (!settings.on || !settings.hasLimits) return '{}';
  final waste = settings.total == null
      ? const <String>{}
      : await ref.watch(dailyLimitWasteAppsProvider.future);
  ref.watch(localeControllerProvider);
  final l10n = await loadBackgroundL10n(ref.read(appDatabaseProvider));
  final rule = StrictUnlockRule.of(
    settings.difficulty.effective(
      hasMentorCode: ref.watch(hardModeAvailableProvider),
    ),
  );
  return jsonEncode({
    'kind': 'limit',
    'apps': settings.apps,
    'total': ?settings.total,
    'totalApps': waste.toList()..sort(),
    'warnMinutes': dailyLimitWarnMinutes,
    'totalName': l10n.dailyLimitTotalName,
    'warnTitle': l10n.dailyLimitWarnTitle('{title}', '{minutes}'),
    'warnBody': l10n.dailyLimitWarnBody,
    'sentence': rule.needsSentence ? l10n.dailyLimitSentence : '',
    'waitSeconds': rule.waitSeconds,
    'unlockMinutes': rule.unlockMinutes,
    'maxUnlocksPerDay': rule.maxPerDay,
    'hard': rule.mentorCode,
    'labels': {
      'title': l10n.dailyLimitScreenTitle('{title}'),
      'until': l10n.salahLockScreenUntil('{time}'),
      // Digits and times on the native screen follow the app's language.
      'localeCode': l10n.localeName,
      'prayed': '',
      'unlockAnyway': l10n.salahLockOpenAnyway,
      'goBack': l10n.salahLockGoBack,
      'typeSentence': rule.needsSentence
          ? l10n.salahLockTypeSentence
          : l10n.dailyLimitSoftQuestion,
      'wait': l10n.salahLockWait('{seconds}'),
      'unlocksLeft': l10n.salahLockUnlocksLeft('{count}'),
      'noUnlocksLeft': l10n.salahLockNoUnlocksLeft,
      'enterCode': l10n.hardEnterCode,
      'wrongCode': l10n.hardWrongCode,
      'noCode': l10n.hardNoCode,
      'notificationTitle': l10n.dailyLimitTitle,
      'notificationBody': l10n.dailyLimitNotificationBody,
      'channelName': l10n.strictLockChannel,
    },
  });
});

/// Keeps the phone's limits equal to the settings (app root, after
/// onboarding).
final dailyLimitSyncProvider = Provider<void>((ref) {
  String? last;
  ref.listen(dailyLimitConfigProvider, (_, next) {
    if (next.hasError) {
      debugPrint('Daily limits lock plan failed: ${next.error}');
    }
    final config = next.value;
    if (config == null || next.isLoading || config == last) return;
    last = config;
    debugPrint('Daily limits lock plan sent (${config.length} chars)');
    unawaited(
      ref.read(salahLockApiProvider).setDailyLimits(config).catchError((
        Object e,
      ) {
        debugPrint('Daily limits sync failed: $e');
      }),
    );
  }, fireImmediately: true);
});
