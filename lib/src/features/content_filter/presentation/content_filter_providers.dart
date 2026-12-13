import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/localization/background_l10n_loader.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/localization/locale_controller.dart';
import '../../mentor/presentation/mentor_unlock.dart';
import '../../settings/data/settings_repository.dart';
import '../../strict/domain/focus_lock.dart';
import '../data/content_filter_api.dart';
import '../data/content_filter_selectors.dart';
import '../domain/content_filter_settings.dart';

final contentFilterApiProvider = Provider<ContentFilterApi>(
  (ref) => const MethodChannelContentFilterApi(),
);

final contentFilterSettingsProvider = StreamProvider<ContentFilterSettings>((
  ref,
) {
  return ref
      .watch(settingsRepositoryProvider)
      .watchSettingValue(contentFilterSettingKey)
      .map(ContentFilterSettings.decode);
});

final contentFilterSettingsNowProvider = Provider<ContentFilterSettings>((
  ref,
) {
  return ref.watch(contentFilterSettingsProvider).value ??
      const ContentFilterSettings();
});

Future<void> saveContentFilterSettings(
  WidgetRef ref,
  ContentFilterSettings settings,
) => ref
    .read(settingsRepositoryProvider)
    .setSettingValue(contentFilterSettingKey, settings.encode());

/// Read again when the user comes back from Android's settings.
final contentFilterStatusProvider = FutureProvider<ContentFilterStatus>(
  (ref) => ref.watch(contentFilterApiProvider).status(),
);

/// The plan sent to the phone (Kotlin `ContentFilterConfig`).
String contentFilterConfigJson(
  ContentFilterSettings settings, {
  required bool hard,
  required List<ShortsSelector> selectors,
  required AppLocalizations l10n,
}) => jsonEncode({
  'on': settings.on,
  'safeSearch': settings.safeSearch,
  'youtube': settings.youtube.value,
  'shorts': settings.shorts.value,
  'shortsMinutes': settings.shortsMinutes,
  'keywords': settings.keywords,
  // The guard needs a mentor's code (hard acts as medium without one).
  'guard': hard && settings.anyOn,
  'selectors': [for (final s in selectors) s.toJson()],
  'labels': {
    'channelName': l10n.contentFilterChannel,
    'notificationTitle': l10n.contentFilterNotificationTitle,
    'notificationBody': l10n.contentFilterNotificationBody,
    'sessionName': l10n.contentFilterSessionName,
    'shortsBlocked': l10n.contentFilterShortsBlockedToast,
    'shortsLimitReached': l10n.contentFilterShortsLimitToast,
    'keywordBlocked': l10n.contentFilterKeywordToast,
    'selfTestFailed': l10n.contentFilterSelfTestToast,
  },
});

final contentFilterConfigProvider = FutureProvider<String>((ref) async {
  final settings = await ref.watch(contentFilterSettingsProvider.future);
  final hard =
      settings.difficulty.effective(
        hasMentorCode: ref.watch(hardModeAvailableProvider),
      ) ==
      StrictDifficulty.hard;
  final selectors = settings.shorts == ShortsMode.off
      ? const <ShortsSelector>[]
      : await ref.watch(shortsSelectorsProvider.future);
  ref.watch(localeControllerProvider);
  final l10n = await loadBackgroundL10n(ref.read(appDatabaseProvider));
  return contentFilterConfigJson(
    settings,
    hard: hard,
    selectors: selectors,
    l10n: l10n,
  );
});

/// Keeps the phone's filter equal to the settings (app root, after
/// onboarding). Signing out clears the synced setting, so the filter stops.
final contentFilterSyncProvider = Provider<void>((ref) {
  String? last;
  ref.listen(contentFilterConfigProvider, (_, next) {
    if (next.hasError) {
      debugPrint('Content filter plan failed: ${next.error}');
    }
    final config = next.value;
    if (config == null || next.isLoading || config == last) return;
    last = config;
    unawaited(
      ref
          .read(contentFilterApiProvider)
          .setConfig(config)
          .then((_) => ref.invalidate(contentFilterStatusProvider))
          .catchError((Object e) {
            debugPrint('Content filter sync failed: $e');
          }),
    );
  }, fireImmediately: true);
});
