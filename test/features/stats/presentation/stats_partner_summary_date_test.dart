import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/presentation/stats_screen.dart';

void main() {
  group('normalizedPartnerStatsSummaryDate', () {
    test('weekly publish and fetch keys use the same rolling range start', () {
      final anchors = <DateTime>[
        DateTime(2026, 6, 29, 8, 15),
        DateTime(2026, 6, 30, 23, 45),
        DateTime(2026, 7, 1, 12, 30),
        DateTime(2026, 7, 2, 6, 5),
        DateTime(2026, 7, 3, 17, 20),
        DateTime(2026, 7, 4, 9),
        DateTime(2026, 7, 5, 21, 10),
      ];

      for (final anchor in anchors) {
        final normalizedAnchor = DateTime(
          anchor.year,
          anchor.month,
          anchor.day,
        );
        final reportStartDate = normalizedAnchor.subtract(
          const Duration(days: 6),
        );

        final publishKey = normalizedPartnerStatsSummaryDate(
          mode: StatsViewMode.week,
          anchor: anchor,
          reportStartDate: reportStartDate,
        );

        final fetchKey = normalizedPartnerStatsSummaryDate(
          mode: StatsViewMode.week,
          anchor: anchor,
        );

        expect(
          fetchKey,
          publishKey,
          reason: 'Publish and fetch keys must match for anchor $anchor.',
        );
        expect(fetchKey, reportStartDate);
      }
    });

    test('30 June 2026 weekly key is 24 June 2026', () {
      final anchor = DateTime(2026, 6, 30, 22, 45);

      final fetchKey = normalizedPartnerStatsSummaryDate(
        mode: StatsViewMode.week,
        anchor: anchor,
      );

      final publishKey = normalizedPartnerStatsSummaryDate(
        mode: StatsViewMode.week,
        anchor: anchor,
        reportStartDate: DateTime(2026, 6, 24, 7, 30),
      );

      expect(fetchKey, DateTime(2026, 6, 24));
      expect(publishKey, DateTime(2026, 6, 24));
    });

    test('today key remains date-only', () {
      final result = normalizedPartnerStatsSummaryDate(
        mode: StatsViewMode.today,
        anchor: DateTime(2026, 6, 30, 23, 59),
      );

      expect(result, DateTime(2026, 6, 30));
    });

    test('month key remains the first day of the anchor month', () {
      final result = normalizedPartnerStatsSummaryDate(
        mode: StatsViewMode.month,
        anchor: DateTime(2026, 6, 30, 23, 59),
        reportStartDate: DateTime(2026, 6, 1, 8),
      );

      expect(result, DateTime(2026, 6));
    });
  });
}
