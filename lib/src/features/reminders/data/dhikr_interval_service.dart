import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/database/default_tracker_category_identity.dart';
import '../../../core/localization/background_l10n_loader.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../../settings/data/settings_repository.dart';
import '../../tracker/data/tracker_repository.dart';
import 'dhikr_interval_settings.dart';

final dhikrIntervalServiceProvider = Provider<DhikrIntervalService>((ref) {
  return DhikrIntervalService(
    settingsRepository: ref.watch(settingsRepositoryProvider),
    trackerRepository: ref.watch(trackerRepositoryProvider),
    loadL10n: () => loadBackgroundL10n(ref.read(appDatabaseProvider)),
  );
});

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
  }) : _settings = settingsRepository,
       _tracker = trackerRepository,
       _loadL10n = loadL10n,
       _channel = channel,
       _isAndroid = isAndroid ?? (!kIsWeb && Platform.isAndroid);

  final SettingsRepository _settings;
  final TrackerRepository _tracker;
  final Future<AppLocalizations> Function() _loadL10n;
  final MethodChannel _channel;
  final bool _isAndroid;

  Stream<DhikrIntervalSettings> watch(DhikrIntervalKind kind) => _settings
      .watchSettingValue(kind.settingKey)
      .distinct()
      .map((raw) => DhikrIntervalSettings.decode(kind, raw));

  Future<DhikrIntervalSettings> read(DhikrIntervalKind kind) async =>
      DhikrIntervalSettings.decode(
        kind,
        await _settings.getSettingValue(kind.settingKey),
      );

  /// Saves [settings] and re-arms the native reminders. Turning a kind on
  /// first makes sure a dhikr tracker item exists for "Recited".
  Future<DhikrIntervalSettings> save(DhikrIntervalSettings settings) async {
    var next = settings;
    if (next.enabled) {
      final itemId = await ensureTrackerItem(next.kind, next.trackerItemId);
      if (itemId != null) next = next.copyWith(trackerItemId: itemId);
    }
    await _settings.setSettingValue(next.kind.settingKey, next.encode());
    await pushToNative();
    return next;
  }

  /// The dhikr tracker item "Recited" adds to: [preferredId] when it still
  /// exists, else an existing Durood/Istighfar item, else a new one.
  Future<String?> ensureTrackerItem(
    DhikrIntervalKind kind,
    String? preferredId,
  ) async {
    try {
      final items = await _tracker.getItems(TrackerSection.dhikr);
      if (preferredId != null && items.any((item) => item.id == preferredId)) {
        return preferredId;
      }
      final categoryId = defaultTrackerCategoryId(
        section: TrackerSection.dhikr,
        canonicalName: _categoryName(kind),
      );
      final keys = _knownItemKeys(kind);
      final byKey = items.where((item) => keys.contains(_metadataKey(item)));
      if (byKey.isNotEmpty) return byKey.first.id;
      final byCategory = items.where((item) => item.categoryId == categoryId);
      if (byCategory.isNotEmpty) return byCategory.first.id;

      final l10n = await _loadL10n();
      return _tracker.createTrackerItem(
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
    } catch (error) {
      debugPrint('Dhikr reminder tracker item failed for ${kind.id}: $error');
      return preferredId;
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
  /// which arms the next reminder.
  Future<bool> pushToNative() async {
    if (!_isAndroid) return false;
    try {
      final l10n = await _loadL10n();
      final settings = [
        for (final kind in DhikrIntervalKind.values) await read(kind),
      ];
      final config = buildDhikrIntervalNativeConfig(
        settings,
        dhikrIntervalNativeLabels(l10n, settings),
      );
      final result = await _channel.invokeMethod<bool>(
        'setDhikrIntervalConfig',
        {'config': config},
      );
      return result == true;
    } catch (error) {
      debugPrint('Dhikr reminder native update failed: $error');
      return false;
    }
  }

  Future<DateTime?> nextFire() async {
    if (!_isAndroid) return null;
    try {
      final millis = await _channel.invokeMethod<int>(
        'getDhikrIntervalNextFire',
      );
      return millis == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(millis);
    } catch (_) {
      return null;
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

  static Set<String> _knownItemKeys(DhikrIntervalKind kind) =>
      kind == DhikrIntervalKind.durood
      ? const {'dhikr_quran_durood_100', 'dhikr_interval_durood'}
      : const {'dhikr_quran_astaghfirullah_100', 'dhikr_interval_istighfar'};

  static String? _metadataKey(TrackerItem item) {
    final raw = item.metadataJson;
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map ? decoded['key'] as String? : null;
    } catch (_) {
      return null;
    }
  }
}

/// Native notification texts; counts use the user's digits.
DhikrIntervalNativeLabels dhikrIntervalNativeLabels(
  AppLocalizations l10n,
  List<DhikrIntervalSettings> settings,
) {
  String countOf(DhikrIntervalKind kind) {
    final count = settings
        .firstWhere(
          (s) => s.kind == kind,
          orElse: () => DhikrIntervalSettings(kind: kind),
        )
        .countPerTap;
    return AppTimeFormatter.localizeDigits('$count', l10n.localeName);
  }

  final durood = countOf(DhikrIntervalKind.durood);
  final istighfar = countOf(DhikrIntervalKind.istighfar);
  return DhikrIntervalNativeLabels(
    duroodTitle: l10n.dhikrIntervalNotifDuroodTitle,
    duroodBody: l10n.dhikrIntervalNotifDuroodBody,
    istighfarTitle: l10n.dhikrIntervalNotifIstighfarTitle,
    istighfarBody: l10n.dhikrIntervalNotifIstighfarBody,
    bothTitle: l10n.dhikrIntervalNotifBothTitle,
    bothBody: l10n.dhikrIntervalNotifBothBody,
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
  );
}
