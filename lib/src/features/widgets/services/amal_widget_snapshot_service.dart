import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';
import 'package:islamic_amal_tracker_v2/core/widgets/home_widget_data_contract.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/background_l10n_loader.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../dua/utils/dua_item_title.dart';
import '../../tracker/data/tracker_repository.dart';
import '../../tracker/presentation/daily_amal/utils/daily_amal_l10n_helper.dart';
import '../models/amal_widget_snapshot.dart';

final amalWidgetSnapshotServiceProvider = Provider<AmalWidgetSnapshotService>(
  (ref) => AmalWidgetSnapshotService(ref),
);

class AmalWidgetSnapshotService {
  AmalWidgetSnapshotService(this._ref);

  static const snapshotKey = HomeWidgetDataContract.amalSnapshotKey;
  static const androidWidgetQualifiedName =
      HomeWidgetDataContract.amalAndroidWidgetQualifiedName;

  final Ref _ref;

  Future<void> refreshSnapshot() async {
    if (kIsWeb || !Platform.isAndroid) return;

    final database = _ref.read(appDatabaseProvider);
    final l10n = await loadBackgroundL10n(database);
    final localeCode = _effectiveLocaleCode(l10n);
    final selectedTheme = _ref.read(themeControllerProvider);
    final tokens = AppTheme.tokensForPreset(selectedTheme);
    final today = AppDateUtils.dateOnly(DateTime.now());

    try {
      await _ref.read(databaseSeedProvider.future);
      final repository = _ref.read(trackerRepositoryProvider);
      final items = await repository.getItems(TrackerSection.dailyAmal);
      final logs = await repository.watchDailyAmalLogsForDate(today).first;
      final categories = await repository.getCategories(
        TrackerSection.dailyAmal,
      );

      await _saveSnapshot(
        buildAmalWidgetSnapshot(
          snapshotDateIso: _dateIso(today),
          l10n: l10n,
          localeCode: localeCode,
          tokens: tokens,
          items: items,
          logs: logs,
          categories: categories,
          titleOverrides: await duaAwareItemTitles(
            database,
            items,
            bangla: localeCode == 'bn',
          ),
        ),
      );
    } catch (_) {
      await _saveSnapshot(
        buildAmalWidgetSnapshot(
          snapshotDateIso: _dateIso(today),
          l10n: l10n,
          localeCode: localeCode,
          tokens: tokens,
          items: const [],
          logs: const [],
          categories: const [],
        ),
      );
    }
  }

  Future<void> _saveSnapshot(AmalWidgetSnapshot snapshot) async {
    await HomeWidget.saveWidgetData<String>(
      snapshotKey,
      jsonEncode(snapshot.toJson()),
    );
    await HomeWidget.updateWidget(
      qualifiedAndroidName: androidWidgetQualifiedName,
    );
  }
}

AmalWidgetSnapshot buildAmalWidgetSnapshot({
  required String snapshotDateIso,
  required AppLocalizations l10n,
  required String localeCode,
  required AppThemeTokens tokens,
  required List<TrackerItem> items,
  required List<DailyAmalLog> logs,
  required List<TrackerCategory> categories,

  /// Item id to the title to show instead (a dua's name in the app's
  /// language, `duaAwareItemTitles`).
  Map<String, String> titleOverrides = const {},
}) {
  final logsByItemId = {for (final log in logs) log.trackerItemId: log};
  final categoriesById = {
    for (final category in categories) category.id: category,
  };
  final pendingItems = items
      .where((item) => !(logsByItemId[item.id]?.isCompleted ?? false))
      .map((item) {
        final category = categoriesById[item.categoryId];
        return AmalWidgetItem(
          trackerItemId: item.id,
          title: DailyAmalL10nHelper.localizeItemTitleWithL10n(
            l10n,
            titleOverrides[item.id] ?? item.title,
          ),
          categoryName: category == null
              ? null
              : DailyAmalL10nHelper.localizeCategoryNameWithL10n(
                  l10n,
                  category.name,
                ),
        );
      })
      .toList(growable: false);

  return AmalWidgetSnapshot(
    snapshotDateIso: snapshotDateIso,
    localeCode: localeCode,
    title: localeCode == 'bn' ? 'আমল' : 'AMAL',
    remainingLabel: pendingItems.isEmpty
        ? l10n.done
        : _remainingLabel(localeCode, pendingItems.length),
    pendingItems: pendingItems,
    emptyTitle: localeCode == 'bn' ? 'সব সম্পন্ন ✓' : 'All completed ✓',
    emptySubtitle: l10n.homeOpenDailyAmal,
    bgColor: _hexColor(tokens.cardBackground),
    primaryTextColor: _hexColor(tokens.textPrimary),
    secondaryTextColor: _hexColor(tokens.textSecondary),
    accentColor: _hexColor(tokens.amalAccent),
    borderColor: _hexColor(tokens.borderColor),
    doneCount: items.length - pendingItems.length,
    totalCount: items.length,
    progressLabel: _digits(
      localeCode,
      '${items.length - pendingItems.length}/${items.length}',
    ),
  );
}

String _remainingLabel(String localeCode, int count) {
  if (localeCode == 'bn') return '${_digits(localeCode, '$count')} বাকি';
  return '$count left';
}

/// Western digits to Bangla ones for the Bangla app.
String _digits(String localeCode, String text) {
  if (localeCode != 'bn') return text;
  const bn = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
  return text.replaceAllMapped(
    RegExp('[0-9]'),
    (m) => bn[m.group(0)!.codeUnitAt(0) - 48],
  );
}

String _effectiveLocaleCode(AppLocalizations l10n) {
  final code = l10n.localeName;
  return code.isEmpty ? 'en' : code;
}

String _dateIso(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

String _hexColor(Color color) {
  final value = color.toARGB32().toRadixString(16).padLeft(8, '0');
  return '#${value.substring(2)}';
}
