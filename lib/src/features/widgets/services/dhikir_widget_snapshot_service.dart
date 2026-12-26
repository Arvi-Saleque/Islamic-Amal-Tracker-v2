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
import '../../tracker/data/tracker_repository.dart';
import '../../tracker/presentation/dhikr/utils/dhikr_l10n_helper.dart';
import '../models/dhikir_widget_snapshot.dart';

final dhikirWidgetSnapshotServiceProvider =
    Provider<DhikirWidgetSnapshotService>(
      (ref) => DhikirWidgetSnapshotService(ref),
    );

class DhikirWidgetSnapshotService {
  DhikirWidgetSnapshotService(this._ref);

  static const snapshotKey = HomeWidgetDataContract.dhikirSnapshotKey;
  static const androidWidgetQualifiedName =
      HomeWidgetDataContract.dhikirAndroidWidgetQualifiedName;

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
      final items = await repository.getItems(TrackerSection.dhikr);
      final logs = await repository.watchDhikrLogsForDate(today).first;
      final categories = await repository.getCategories(TrackerSection.dhikr);

      await _saveSnapshot(
        buildDhikirWidgetSnapshot(
          snapshotDateIso: _dateIso(today),
          l10n: l10n,
          localeCode: localeCode,
          tokens: tokens,
          items: items,
          logs: logs,
          categories: categories,
        ),
      );
    } catch (_) {
      await _saveSnapshot(
        buildDhikirWidgetSnapshot(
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

  Future<void> _saveSnapshot(DhikirWidgetSnapshot snapshot) async {
    await HomeWidget.saveWidgetData<String>(
      snapshotKey,
      jsonEncode(snapshot.toJson()),
    );
    await HomeWidget.updateWidget(
      qualifiedAndroidName: androidWidgetQualifiedName,
    );
  }
}

DhikirWidgetSnapshot buildDhikirWidgetSnapshot({
  required String snapshotDateIso,
  required AppLocalizations l10n,
  required String localeCode,
  required AppThemeTokens tokens,
  required List<TrackerItem> items,
  required List<DhikrLog> logs,
  required List<TrackerCategory> categories,
}) {
  final logsByItemId = {for (final log in logs) log.trackerItemId: log};
  final categoriesById = {
    for (final category in categories) category.id: category,
  };

  final dhikirItems = items
      .map((item) {
        final category = categoriesById[item.categoryId];
        final log = logsByItemId[item.id];
        final currentCount = log?.completedCount ?? 0;
        final targetCount = item.targetValue?.toInt() ?? 0;

        return DhikirWidgetItem(
          trackerItemId: item.id,
          title: DhikrL10nHelper.localizeItemTitleWithL10n(l10n, item.title),
          categoryName: category?.name == null
              ? null
              : DhikrL10nHelper.localizeCategoryNameWithL10n(
                  l10n,
                  category!.name,
                ),
          completedCount: currentCount,
          targetCount: targetCount,
        );
      })
      .toList(growable: false);

  return DhikirWidgetSnapshot(
    snapshotDateIso: snapshotDateIso,
    localeCode: localeCode,
    title: localeCode == 'bn' ? 'জিকির' : 'DHIKIR',
    emptyTitle: localeCode == 'bn' ? 'কোনো জিকির নেই' : 'No Dhikir added',
    emptySubtitle: localeCode == 'bn'
        ? 'অ্যাপ থেকে যুক্ত করুন'
        : 'Add from the app',
    items: dhikirItems,
    bgColor: _hexColor(tokens.cardBackground),
    primaryTextColor: _hexColor(tokens.textPrimary),
    secondaryTextColor: _hexColor(tokens.textSecondary),
    accentColor: _hexColor(
      tokens.amalAccent,
    ), // We can use amalAccent for Dhikir too, or perhaps primary/primaryLight
    borderColor: _hexColor(tokens.borderColor),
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
