import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations_en.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/models/dhikir_widget_snapshot.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/services/dhikir_widget_snapshot_service.dart';

void main() {
  test('legacy Dhikir snapshot without a date is stale by default', () {
    final snapshot = DhikirWidgetSnapshot.fromJson(const <String, dynamic>{});
    expect(snapshot.snapshotDateIso, isEmpty);
  });

  test(
    'buildDhikirWidgetSnapshot maps colors correctly and preserves structure',
    () {
      final l10n = AppLocalizationsEn();
      final tokens = AppTheme.tokensForPreset(AppThemePreset.blackGold);

      final snapshot = buildDhikirWidgetSnapshot(
        snapshotDateIso: '2026-05-30',
        l10n: l10n,
        localeCode: 'en',
        tokens: tokens,
        items: const [],
        logs: const [],
        categories: const [],
      );

      // Helper to format color to matching format in snapshot service
      String hexColor(Color color) {
        final value = color.toARGB32().toRadixString(16).padLeft(8, '0');
        return '#${value.substring(2)}';
      }

      expect(snapshot.accentColor, hexColor(tokens.amalAccent));
      expect(snapshot.snapshotDateIso, '2026-05-30');
      expect(
        DhikirWidgetSnapshot.fromJson(snapshot.toJson()).snapshotDateIso,
        '2026-05-30',
      );
      expect(snapshot.bgColor, hexColor(tokens.cardBackground));
      expect(snapshot.primaryTextColor, hexColor(tokens.textPrimary));
      expect(snapshot.secondaryTextColor, hexColor(tokens.textSecondary));
      expect(snapshot.borderColor, hexColor(tokens.borderColor));
      expect(snapshot.items, isEmpty);
    },
  );

  test(
    'DhikirWidgetSnapshot preserves targetCount nullable type and structure',
    () {
      const item = DhikirWidgetItem(
        trackerItemId: 'item-1',
        title: 'Subhanallah',
        categoryName: 'Dhikr',
        completedCount: 33,
        targetCount: null, // targetCount must remain nullable
      );

      expect(item.targetCount, isNull);

      final json = item.toJson();
      expect(json['targetCount'], isNull);

      final parsedItem = DhikirWidgetItem.fromJson(json);
      expect(parsedItem.targetCount, isNull);
    },
  );
}
